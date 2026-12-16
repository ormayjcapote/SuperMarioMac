import Cocoa
import SpriteKit

func drawGradient(_ ctx: CGContext, rect: CGRect, top: NSColor, bottom: NSColor) {
    let cs = CGColorSpaceCreateDeviceRGB()
    if let grad = CGGradient(colorsSpace: cs, colors: [bottom.cgColor, top.cgColor] as CFArray, locations: [0, 1]) {
        ctx.saveGState()
        ctx.clip(to: rect)
        ctx.drawLinearGradient(grad, start: CGPoint(x: rect.midX, y: rect.minY), end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        ctx.restoreGState()
    }
}

func drawHill(_ ctx: CGContext, cx: CGFloat, baseY: CGFloat, w: CGFloat, h: CGFloat, color: NSColor, hi: NSColor) {
    ctx.saveGState()
    ctx.setFillColor(color.cgColor)
    ctx.fillEllipse(in: CGRect(x: cx - w / 2, y: baseY - h * 0.45, width: w, height: h))
    ctx.setFillColor(hi.cgColor)
    ctx.fillEllipse(in: CGRect(x: cx - w * 0.25, y: baseY + h * 0.15, width: w * 0.22, height: h * 0.16))
    ctx.restoreGState()
}

func drawCenteredText(_ text: String, in rect: CGRect, font: NSFont, color: NSColor, shadow: Bool = true) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    var attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: para
    ]
    if shadow {
        let s = NSShadow()
        s.shadowColor = NSColor(white: 0, alpha: 0.65)
        s.shadowOffset = NSSize(width: 2, height: -2)
        s.shadowBlurRadius = 2
        attrs[.shadow] = s
    }
    NSString(string: text).draw(in: rect, withAttributes: attrs)
}

func renderScreenshot(levelIndex: Int, cameraStartCol: Int, showTitleOverlay: Bool, outPath: String) {
    let width = 960
    let height = 600
    let tileSize: CGFloat = 40
    let def = LevelCatalog.allLevels[levelIndex]

    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return }

    ctx.interpolationQuality = .none
    ctx.setShouldAntialias(false)

    // 1. Rich Sky / Atmospheric Background
    let fullRect = CGRect(x: 0, y: 0, width: width, height: height)
    if def.theme == .meadow {
        drawGradient(ctx, rect: fullRect,
                     top: NSColor(red: 0.22, green: 0.48, blue: 0.96, alpha: 1.0),
                     bottom: NSColor(red: 0.56, green: 0.80, blue: 1.00, alpha: 1.0))
        // Distant parallax hills
        drawHill(ctx, cx: 140, baseY: 80, w: 320, h: 240,
                 color: NSColor(red: 0.16, green: 0.58, blue: 0.28, alpha: 0.85),
                 hi: NSColor(red: 0.26, green: 0.72, blue: 0.36, alpha: 0.85))
        drawHill(ctx, cx: 520, baseY: 80, w: 420, h: 300,
                 color: NSColor(red: 0.14, green: 0.52, blue: 0.24, alpha: 0.85),
                 hi: NSColor(red: 0.24, green: 0.68, blue: 0.34, alpha: 0.85))
        drawHill(ctx, cx: 880, baseY: 80, w: 280, h: 210,
                 color: NSColor(red: 0.18, green: 0.62, blue: 0.30, alpha: 0.85),
                 hi: NSColor(red: 0.30, green: 0.76, blue: 0.40, alpha: 0.85))
    } else if def.theme == .castle {
        drawGradient(ctx, rect: fullRect,
                     top: NSColor(red: 0.08, green: 0.03, blue: 0.05, alpha: 1.0),
                     bottom: NSColor(red: 0.26, green: 0.06, blue: 0.05, alpha: 1.0))
        // Subtle fortress stone pillars & arches
        ctx.setFillColor(NSColor(red: 0.18, green: 0.10, blue: 0.12, alpha: 0.55).cgColor)
        for px in stride(from: 60, to: width, by: 220) {
            ctx.fill(CGRect(x: px, y: 80, width: 44, height: 440))
            // Torch glow
            ctx.setFillColor(NSColor(red: 1.0, green: 0.48, blue: 0.08, alpha: 0.22).cgColor)
            ctx.fillEllipse(in: CGRect(x: px - 26, y: 340, width: 96, height: 96))
            ctx.setFillColor(NSColor(red: 1.0, green: 0.76, blue: 0.18, alpha: 0.90).cgColor)
            ctx.fill(CGRect(x: px + 16, y: 382, width: 12, height: 18))
            ctx.setFillColor(NSColor(red: 0.18, green: 0.10, blue: 0.12, alpha: 0.55).cgColor)
        }
        // Lava glow at bottom
        drawGradient(ctx, rect: CGRect(x: 0, y: 0, width: width, height: 140),
                     top: NSColor(red: 1.0, green: 0.30, blue: 0.04, alpha: 0.0),
                     bottom: NSColor(red: 1.0, green: 0.35, blue: 0.05, alpha: 0.32))
    } else {
        ctx.setFillColor(def.theme.skyColor.cgColor)
        ctx.fill(fullRect)
    }

    let camX = CGFloat(cameraStartCol) * tileSize
    let rowCount = def.rows.count

    func drawTex(_ tex: SKTexture, rect: CGRect) {
        if let cg = SpriteFactory.shared.cgImage(for: tex) {
            ctx.draw(cg, in: rect)
        }
    }

    // Clouds
    if def.theme == .meadow || def.theme == .desert || def.theme == .ice {
        let cloudTex = SpriteFactory.shared.cloudTexture()
        for i in 0..<4 {
            drawTex(cloudTex, rect: CGRect(x: CGFloat(i * 250 + 55), y: CGFloat(445 + (i % 2) * 32), width: 104, height: 52))
        }
    }

    // Tiles & entities
    for (rIdx, rowStr) in def.rows.enumerated() {
        let row = rowCount - 1 - rIdx
        for (col, ch) in rowStr.enumerated() {
            let x = CGFloat(col) * tileSize - camX
            let y = CGFloat(row) * tileSize
            if x < -tileSize || x > CGFloat(width) + tileSize { continue }
            let rect = CGRect(x: x, y: y, width: tileSize, height: tileSize)
            switch ch {
            case "#": drawTex(SpriteFactory.shared.groundTexture(theme: def.theme), rect: rect)
            case "B": drawTex(SpriteFactory.shared.brickTexture(theme: def.theme), rect: rect)
            case "?", "M": drawTex(SpriteFactory.shared.questionBlockTexture(used: false), rect: rect)
            case "T": drawTex(SpriteFactory.shared.pipeTexture(isTop: true), rect: rect)
            case "P": drawTex(SpriteFactory.shared.pipeTexture(isTop: false), rect: rect)
            case "L": drawTex(SpriteFactory.shared.lavaTexture(), rect: rect)
            case "C": drawTex(SpriteFactory.shared.coinTexture(), rect: CGRect(x: x + 8, y: y + 6, width: 24, height: 28))
            case "G": drawTex(SpriteFactory.shared.goombaTexture(frame: 0), rect: CGRect(x: x + 3, y: y, width: 34, height: 34))
            case "K": drawTex(SpriteFactory.shared.koopaTexture(frame: 0), rect: CGRect(x: x + 3, y: y, width: 34, height: 42))
            case "W": drawTex(SpriteFactory.shared.bossTexture(frame: 0), rect: CGRect(x: x - 14, y: y, width: 68, height: 68))
            case "S": drawTex(SpriteFactory.shared.playerTexture(big: true, frame: 1), rect: CGRect(x: x + 5, y: y, width: 30, height: 50))
            case "F":
                ctx.setFillColor(NSColor(white: 0.92, alpha: 1.0).cgColor)
                ctx.fill(CGRect(x: x + 16, y: y, width: 8, height: tileSize * 6.5))
                ctx.setFillColor(NSColor(red: 1.0, green: 0.86, blue: 0.14, alpha: 1.0).cgColor)
                ctx.fillEllipse(in: CGRect(x: x + 12, y: y + tileSize * 6.5 - 6, width: 16, height: 16))
                drawTex(SpriteFactory.shared.flagTexture(), rect: CGRect(x: x + 24, y: y + tileSize * 5.6, width: 44, height: 30))
            default: break
            }
        }
    }

    // Dynamic action elements per screenshot
    let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx

    if !showTitleOverlay && levelIndex == 0 {
        // Mario jumping up towards ? block + Mushroom!
        drawTex(SpriteFactory.shared.playerTexture(big: true, frame: 1), rect: CGRect(x: 196, y: 175, width: 30, height: 50))
        drawTex(SpriteFactory.shared.mushroomTexture(), rect: CGRect(x: 164, y: 280, width: 32, height: 32))
        drawCenteredText("+100", in: CGRect(x: 130, y: 315, width: 100, height: 24),
                         font: NSFont(name: "Menlo-Bold", size: 16) ?? NSFont.boldSystemFont(ofSize: 16),
                         color: NSColor(red: 1.0, green: 0.88, blue: 0.18, alpha: 1.0))
    } else if !showTitleOverlay && levelIndex == 4 {
        // Mario mid-stomp vs Boss!
        drawTex(SpriteFactory.shared.playerTexture(big: true, frame: 1), rect: CGRect(x: 240, y: 168, width: 30, height: 50))
        drawCenteredText("HIT! HP:2", in: CGRect(x: 315, y: 195, width: 120, height: 24),
                         font: NSFont(name: "Menlo-Bold", size: 15) ?? NSFont.boldSystemFont(ofSize: 15),
                         color: NSColor(red: 1.0, green: 0.56, blue: 0.14, alpha: 1.0))
    }

    // HUD Bar
    ctx.setFillColor(NSColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 0.82).cgColor)
    ctx.fill(CGRect(x: 0, y: height - 46, width: width, height: 46))
    let hudAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont(name: "Menlo-Bold", size: 15) ?? NSFont.boldSystemFont(ofSize: 15),
        .foregroundColor: NSColor.white
    ]
    NSString(string: "SCORE 002450").draw(at: NSPoint(x: 18, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "COINS x14").draw(at: NSPoint(x: 185, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "LEVEL \(def.number)/5: \(def.name.uppercased())").draw(at: NSPoint(x: 335, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "LIVES x3   TIME 278").draw(at: NSPoint(x: 750, y: height - 32), withAttributes: hudAttrs)

    // Sleek Title Screen Overlay
    if showTitleOverlay {
        ctx.setFillColor(NSColor(red: 0.03, green: 0.04, blue: 0.09, alpha: 0.62).cgColor)
        ctx.fill(fullRect)

        // Centered glass card
        let cardRect = CGRect(x: 150, y: 115, width: 660, height: 365)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.setFillColor(NSColor(red: 0.07, green: 0.09, blue: 0.18, alpha: 0.90).cgColor)
        ctx.addPath(cardPath)
        ctx.fillPath()
        ctx.setStrokeColor(NSColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 0.55).cgColor)
        ctx.setLineWidth(2.5)
        ctx.addPath(cardPath)
        ctx.strokePath()

        drawCenteredText("SUPER MARIO MAC", in: CGRect(x: 150, y: 388, width: 660, height: 60),
                         font: NSFont(name: "Menlo-Bold", size: 46) ?? NSFont.boldSystemFont(ofSize: 46),
                         color: NSColor(red: 1.0, green: 0.84, blue: 0.16, alpha: 1.0))

        drawCenteredText("5-Level Native macOS Platformer  •  Español & English", in: CGRect(x: 150, y: 342, width: 660, height: 30),
                         font: NSFont(name: "Menlo-Bold", size: 17) ?? NSFont.boldSystemFont(ofSize: 17),
                         color: .white)

        drawCenteredText("Press ENTER or SPACE to Start", in: CGRect(x: 150, y: 292, width: 660, height: 26),
                         font: NSFont(name: "Menlo", size: 15) ?? NSFont.systemFont(ofSize: 15),
                         color: NSColor(white: 0.85, alpha: 1.0), shadow: false)

        // Language button
        let langRect = CGRect(x: 335, y: 226, width: 290, height: 40)
        let langPath = CGPath(roundedRect: langRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setFillColor(NSColor(red: 0.18, green: 0.38, blue: 0.78, alpha: 1.0).cgColor)
        ctx.addPath(langPath)
        ctx.fillPath()
        drawCenteredText("Language: English / Español (L)", in: CGRect(x: 335, y: 235, width: 290, height: 22),
                         font: NSFont(name: "Menlo-Bold", size: 13) ?? NSFont.boldSystemFont(ofSize: 13),
                         color: .white, shadow: false)

        // PayPal button
        let payRect = CGRect(x: 245, y: 168, width: 470, height: 42)
        let payPath = CGPath(roundedRect: payRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setFillColor(NSColor(red: 0.98, green: 0.76, blue: 0.14, alpha: 1.0).cgColor)
        ctx.addPath(payPath)
        ctx.fillPath()
        drawCenteredText("Donate via PayPal (ormayjcapote@gmail.com)", in: CGRect(x: 245, y: 178, width: 470, height: 22),
                         font: NSFont(name: "Menlo-Bold", size: 14) ?? NSFont.boldSystemFont(ofSize: 14),
                         color: NSColor(red: 0.10, green: 0.08, blue: 0.04, alpha: 1.0), shadow: false)

        drawCenteredText("Accessibility: High Contrast (H)  |  75% Assist (G)  |  VoiceOver (V)",
                         in: CGRect(x: 150, y: 130, width: 660, height: 22),
                         font: NSFont(name: "Menlo", size: 12) ?? NSFont.systemFont(ofSize: 12),
                         color: NSColor(white: 0.70, alpha: 1.0), shadow: false)
    }

    NSGraphicsContext.restoreGraphicsState()

    if let img = ctx.makeImage() {
        let rep = NSBitmapImageRep(cgImage: img)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: outPath))
            print("Saved screenshot: \(outPath)")
        }
    }
}

@main
struct ScreenshotRunner {
    static func main() {
        let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "screenshots"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        renderScreenshot(levelIndex: 0, cameraStartCol: 0, showTitleOverlay: true, outPath: "\(dir)/title_screen.png")
        renderScreenshot(levelIndex: 0, cameraStartCol: 8, showTitleOverlay: false, outPath: "\(dir)/level1_meadow.png")
        renderScreenshot(levelIndex: 4, cameraStartCol: 72, showTitleOverlay: false, outPath: "\(dir)/level5_castle.png")
    }
}
