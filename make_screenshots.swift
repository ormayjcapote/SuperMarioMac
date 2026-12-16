import Cocoa
import SpriteKit

// Renders authentic 960x600 screenshots directly from LevelCatalog + SpriteFactory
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

    // Sky
    ctx.setFillColor(def.theme.skyColor.cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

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
            drawTex(cloudTex, rect: CGRect(x: CGFloat(i * 250 + 60), y: CGFloat(440 + (i % 2) * 35), width: 96, height: 48))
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
                drawTex(SpriteFactory.shared.flagTexture(), rect: CGRect(x: x + 24, y: y + tileSize * 5.6, width: 44, height: 30))
            default: break
            }
        }
    }

    // Place hero in action if not spawn view
    if cameraStartCol > 5 {
        drawTex(SpriteFactory.shared.playerTexture(big: true, frame: 1), rect: CGRect(x: 220, y: 120, width: 30, height: 50))
    }

    // HUD Bar
    ctx.setFillColor(NSColor(red: 0.05, green: 0.05, blue: 0.09, alpha: 0.78).cgColor)
    ctx.fill(CGRect(x: 0, y: height - 46, width: width, height: 46))

    let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx

    let hudAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont(name: "Menlo-Bold", size: 15) ?? NSFont.boldSystemFont(ofSize: 15),
        .foregroundColor: NSColor.white
    ]
    NSString(string: "SCORE 002450").draw(at: NSPoint(x: 18, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "COINS x14").draw(at: NSPoint(x: 185, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "LEVEL \(def.number)/5: \(def.name.uppercased())").draw(at: NSPoint(x: 345, y: height - 32), withAttributes: hudAttrs)
    NSString(string: "LIVES x3   TIME 278").draw(at: NSPoint(x: 755, y: height - 32), withAttributes: hudAttrs)

    if showTitleOverlay {
        ctx.setFillColor(NSColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 0.76).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Menlo-Bold", size: 46) ?? NSFont.boldSystemFont(ofSize: 46),
            .foregroundColor: NSColor(red: 1.0, green: 0.84, blue: 0.16, alpha: 1.0)
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Menlo-Bold", size: 20) ?? NSFont.boldSystemFont(ofSize: 20),
            .foregroundColor: NSColor.white
        ]
        let btnAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Menlo-Bold", size: 15) ?? NSFont.boldSystemFont(ofSize: 15),
            .foregroundColor: NSColor(red: 0.10, green: 0.08, blue: 0.04, alpha: 1.0)
        ]
        NSString(string: "SUPER MARIO MAC").draw(at: NSPoint(x: 270, y: 370), withAttributes: titleAttrs)
        NSString(string: "Classic 5-Level Adventure  |  Español & English").draw(at: NSPoint(x: 205, y: 318), withAttributes: subAttrs)

        // PayPal badge
        ctx.setFillColor(NSColor(red: 0.96, green: 0.72, blue: 0.12, alpha: 0.96).cgColor)
        ctx.fill(CGRect(x: 255, y: 200, width: 450, height: 42))
        NSString(string: "Donate via PayPal (ormayjcapote@gmail.com)").draw(at: NSPoint(x: 285, y: 212), withAttributes: btnAttrs)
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
