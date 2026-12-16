import Cocoa
import SpriteKit

enum LevelTheme {
    case meadow
    case underground
    case desert
    case ice
    case castle

    var skyColor: NSColor {
        switch self {
        case .meadow:      return NSColor(red: 0.36, green: 0.58, blue: 0.99, alpha: 1.0)
        case .underground: return NSColor(red: 0.06, green: 0.07, blue: 0.15, alpha: 1.0)
        case .desert:      return NSColor(red: 0.95, green: 0.68, blue: 0.38, alpha: 1.0)
        case .ice:         return NSColor(red: 0.68, green: 0.88, blue: 0.98, alpha: 1.0)
        case .castle:      return NSColor(red: 0.14, green: 0.06, blue: 0.08, alpha: 1.0)
        }
    }

    var groundTopColor: NSColor {
        switch self {
        case .meadow:      return NSColor(red: 0.20, green: 0.72, blue: 0.24, alpha: 1.0)
        case .underground: return NSColor(red: 0.22, green: 0.45, blue: 0.72, alpha: 1.0)
        case .desert:      return NSColor(red: 0.92, green: 0.76, blue: 0.42, alpha: 1.0)
        case .ice:         return NSColor(red: 0.88, green: 0.97, blue: 1.00, alpha: 1.0)
        case .castle:      return NSColor(red: 0.42, green: 0.40, blue: 0.44, alpha: 1.0)
        }
    }

    var groundBodyColor: NSColor {
        switch self {
        case .meadow:      return NSColor(red: 0.65, green: 0.36, blue: 0.18, alpha: 1.0)
        case .underground: return NSColor(red: 0.14, green: 0.24, blue: 0.42, alpha: 1.0)
        case .desert:      return NSColor(red: 0.76, green: 0.52, blue: 0.24, alpha: 1.0)
        case .ice:         return NSColor(red: 0.45, green: 0.72, blue: 0.88, alpha: 1.0)
        case .castle:      return NSColor(red: 0.26, green: 0.24, blue: 0.28, alpha: 1.0)
        }
    }

    var brickColor: NSColor {
        switch self {
        case .meadow:      return NSColor(red: 0.76, green: 0.34, blue: 0.16, alpha: 1.0)
        case .underground: return NSColor(red: 0.20, green: 0.42, blue: 0.64, alpha: 1.0)
        case .desert:      return NSColor(red: 0.82, green: 0.56, blue: 0.26, alpha: 1.0)
        case .ice:         return NSColor(red: 0.56, green: 0.80, blue: 0.94, alpha: 1.0)
        case .castle:      return NSColor(red: 0.38, green: 0.34, blue: 0.38, alpha: 1.0)
        }
    }
}

final class SpriteFactory {
    static let shared = SpriteFactory()
    private var cache: [String: SKTexture] = [:]
    private var cgMap: [ObjectIdentifier: CGImage] = [:]

    private init() {}

    func cgImage(for texture: SKTexture) -> CGImage? {
        return cgMap[ObjectIdentifier(texture)]
    }

    private func makeTexture(key: String, width: Int, height: Int, draw: (CGContext) -> Void) -> SKTexture {
        if let existing = cache[key] {
            return existing
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return SKTexture()
        }
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        draw(ctx)

        let cgImage = ctx.makeImage()!
        let tex = SKTexture(cgImage: cgImage)
        tex.filteringMode = .nearest
        cache[key] = tex
        cgMap[ObjectIdentifier(tex)] = cgImage
        return tex
    }

    private func fill(_ ctx: CGContext, _ color: NSColor, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
        ctx.setFillColor(color.cgColor)
        ctx.fill(CGRect(x: x, y: y, width: w, height: h))
    }

    func groundTexture(theme: LevelTheme) -> SKTexture {
        return makeTexture(key: "ground_\(theme)", width: 16, height: 16) { ctx in
            fill(ctx, theme.groundBodyColor, 0, 0, 16, 16)
            // Subtle stone/dirt speckles
            let dark = theme.groundBodyColor.blended(withFraction: 0.3, of: .black) ?? .black
            let light = theme.groundBodyColor.blended(withFraction: 0.2, of: .white) ?? .white
            fill(ctx, dark, 2, 2, 3, 2)
            fill(ctx, dark, 10, 5, 3, 3)
            fill(ctx, light, 5, 7, 2, 2)
            fill(ctx, dark, 1, 9, 2, 2)
            // Top turf / cap (y=12..15 in CoreGraphics bottom-up coords)
            fill(ctx, theme.groundTopColor, 0, 12, 16, 4)
            let topHighlight = theme.groundTopColor.blended(withFraction: 0.25, of: .white) ?? .white
            fill(ctx, topHighlight, 0, 15, 16, 1)
            fill(ctx, theme.groundTopColor, 2, 11, 3, 1)
            fill(ctx, theme.groundTopColor, 9, 11, 4, 1)
        }
    }

    func brickTexture(theme: LevelTheme) -> SKTexture {
        return makeTexture(key: "brick_\(theme)", width: 16, height: 16) { ctx in
            let mortar = NSColor(red: 0.15, green: 0.10, blue: 0.08, alpha: 1.0)
            let base = theme.brickColor
            let hi = base.blended(withFraction: 0.22, of: .white) ?? base
            fill(ctx, mortar, 0, 0, 16, 16)
            // Row 1
            fill(ctx, base, 1, 1, 6, 6)
            fill(ctx, hi, 1, 6, 6, 1)
            fill(ctx, base, 9, 1, 6, 6)
            fill(ctx, hi, 9, 6, 6, 1)
            // Row 2 (offset)
            fill(ctx, base, 0, 9, 3, 6)
            fill(ctx, hi, 0, 14, 3, 1)
            fill(ctx, base, 5, 9, 6, 6)
            fill(ctx, hi, 5, 14, 6, 1)
            fill(ctx, base, 13, 9, 3, 6)
            fill(ctx, hi, 13, 14, 3, 1)
        }
    }

    func questionBlockTexture(used: Bool) -> SKTexture {
        return makeTexture(key: "qblock_\(used)", width: 16, height: 16) { ctx in
            let border = NSColor(red: 0.25, green: 0.14, blue: 0.05, alpha: 1.0)
            fill(ctx, border, 0, 0, 16, 16)
            if used {
                let metal = NSColor(red: 0.55, green: 0.44, blue: 0.34, alpha: 1.0)
                let dark = NSColor(red: 0.40, green: 0.32, blue: 0.24, alpha: 1.0)
                fill(ctx, metal, 1, 1, 14, 14)
                fill(ctx, dark, 2, 2, 1, 1)
                fill(ctx, dark, 13, 2, 1, 1)
                fill(ctx, dark, 2, 13, 1, 1)
                fill(ctx, dark, 13, 13, 1, 1)
            } else {
                let gold = NSColor(red: 0.98, green: 0.74, blue: 0.14, alpha: 1.0)
                let hi = NSColor(red: 1.0, green: 0.90, blue: 0.45, alpha: 1.0)
                let qColor = NSColor(red: 0.98, green: 0.96, blue: 0.90, alpha: 1.0)
                let shadow = NSColor(red: 0.52, green: 0.28, blue: 0.06, alpha: 1.0)
                fill(ctx, gold, 1, 1, 14, 14)
                fill(ctx, hi, 1, 14, 14, 1)
                fill(ctx, hi, 1, 1, 1, 14)
                // Bolts
                fill(ctx, shadow, 2, 2, 1, 1)
                fill(ctx, shadow, 13, 2, 1, 1)
                fill(ctx, shadow, 2, 13, 1, 1)
                fill(ctx, shadow, 13, 13, 1, 1)
                // '?' mark
                fill(ctx, qColor, 5, 11, 6, 2)
                fill(ctx, qColor, 9, 8, 2, 3)
                fill(ctx, qColor, 7, 7, 3, 2)
                fill(ctx, qColor, 7, 5, 2, 2)
                fill(ctx, qColor, 7, 2, 2, 2)
            }
        }
    }

    func pipeTexture(isTop: Bool) -> SKTexture {
        return makeTexture(key: "pipe_\(isTop)", width: 16, height: 16) { ctx in
            let outline = NSColor(red: 0.05, green: 0.22, blue: 0.06, alpha: 1.0)
            let dark = NSColor(red: 0.08, green: 0.50, blue: 0.12, alpha: 1.0)
            let mid = NSColor(red: 0.18, green: 0.76, blue: 0.22, alpha: 1.0)
            let hi = NSColor(red: 0.55, green: 0.95, blue: 0.45, alpha: 1.0)
            if isTop {
                fill(ctx, outline, 0, 0, 16, 16)
                fill(ctx, mid, 1, 1, 14, 14)
                fill(ctx, hi, 3, 1, 3, 14)
                fill(ctx, dark, 11, 1, 4, 14)
                fill(ctx, outline, 0, 0, 16, 1)
            } else {
                fill(ctx, outline, 1, 0, 14, 16)
                fill(ctx, mid, 2, 0, 12, 16)
                fill(ctx, hi, 4, 0, 2, 16)
                fill(ctx, dark, 11, 0, 3, 16)
            }
        }
    }

    func lavaTexture() -> SKTexture {
        return makeTexture(key: "lava", width: 16, height: 16) { ctx in
            let deep = NSColor(red: 0.85, green: 0.16, blue: 0.04, alpha: 1.0)
            let mid = NSColor(red: 0.98, green: 0.44, blue: 0.08, alpha: 1.0)
            let bright = NSColor(red: 1.0, green: 0.85, blue: 0.22, alpha: 1.0)
            fill(ctx, deep, 0, 0, 16, 16)
            fill(ctx, mid, 0, 10, 16, 6)
            fill(ctx, bright, 1, 13, 5, 2)
            fill(ctx, bright, 9, 12, 6, 2)
            fill(ctx, mid, 3, 4, 4, 2)
            fill(ctx, mid, 10, 6, 3, 2)
        }
    }

    func platformTexture() -> SKTexture {
        return makeTexture(key: "platform", width: 16, height: 8) { ctx in
            let border = NSColor(red: 0.24, green: 0.14, blue: 0.06, alpha: 1.0)
            let wood = NSColor(red: 0.86, green: 0.56, blue: 0.22, alpha: 1.0)
            let hi = NSColor(red: 0.98, green: 0.78, blue: 0.42, alpha: 1.0)
            fill(ctx, border, 0, 0, 16, 8)
            fill(ctx, wood, 1, 1, 14, 6)
            fill(ctx, hi, 1, 6, 14, 1)
        }
    }

    func coinTexture() -> SKTexture {
        return makeTexture(key: "coin", width: 12, height: 14) { ctx in
            let border = NSColor(red: 0.65, green: 0.42, blue: 0.04, alpha: 1.0)
            let gold = NSColor(red: 1.0, green: 0.84, blue: 0.12, alpha: 1.0)
            let hi = NSColor(red: 1.0, green: 0.98, blue: 0.68, alpha: 1.0)
            fill(ctx, border, 3, 0, 6, 14)
            fill(ctx, border, 1, 2, 10, 10)
            fill(ctx, gold, 3, 1, 6, 12)
            fill(ctx, gold, 2, 2, 8, 10)
            fill(ctx, hi, 4, 3, 2, 8)
        }
    }

    func mushroomTexture() -> SKTexture {
        return makeTexture(key: "mushroom", width: 16, height: 16) { ctx in
            let red = NSColor(red: 0.92, green: 0.16, blue: 0.14, alpha: 1.0)
            let white = NSColor(red: 0.99, green: 0.98, blue: 0.94, alpha: 1.0)
            let skin = NSColor(red: 0.98, green: 0.84, blue: 0.64, alpha: 1.0)
            let dark = NSColor(red: 0.14, green: 0.10, blue: 0.08, alpha: 1.0)
            // Stem
            fill(ctx, skin, 4, 0, 8, 7)
            fill(ctx, dark, 6, 3, 1, 3)
            fill(ctx, dark, 9, 3, 1, 3)
            // Cap
            fill(ctx, red, 1, 7, 14, 6)
            fill(ctx, red, 3, 13, 10, 2)
            // Spots
            fill(ctx, white, 3, 9, 3, 3)
            fill(ctx, white, 10, 9, 3, 3)
            fill(ctx, white, 6, 12, 4, 2)
        }
    }

    func playerTexture(big: Bool, frame: Int) -> SKTexture {
        let h = big ? 24 : 16
        return makeTexture(key: "player_\(big)_\(frame)", width: 16, height: h) { ctx in
            let red = NSColor(red: 0.90, green: 0.14, blue: 0.14, alpha: 1.0)
            let blue = NSColor(red: 0.12, green: 0.34, blue: 0.85, alpha: 1.0)
            let skin = NSColor(red: 0.99, green: 0.80, blue: 0.58, alpha: 1.0)
            let brown = NSColor(red: 0.42, green: 0.22, blue: 0.08, alpha: 1.0)
            let gold = NSColor(red: 1.0, green: 0.85, blue: 0.15, alpha: 1.0)
            let yOff = big ? 8 : 0

            // Shoes
            let step = (frame == 1) ? 1 : 0
            fill(ctx, brown, 2 - step, 0, 5, 3)
            fill(ctx, brown, 9 + step, 0, 5, 3)

            // Overalls / Legs
            fill(ctx, blue, 3, 3, 10, big ? 10 : 5)
            // Buttons
            fill(ctx, gold, 5, 5 + (big ? 4 : 0), 2, 2)
            fill(ctx, gold, 9, 5 + (big ? 4 : 0), 2, 2)

            // Shirt & Arms
            fill(ctx, red, 2, 6 + yOff - (big ? 2 : 0), 12, big ? 5 : 3)
            fill(ctx, skin, 1, 5 + yOff - (big ? 2 : 0), 2, 3)
            fill(ctx, skin, 13, 5 + yOff - (big ? 2 : 0), 2, 3)

            // Head
            fill(ctx, skin, 4, 9 + yOff, 9, 5)
            // Hair & Mustache
            fill(ctx, brown, 3, 11 + yOff, 3, 3)
            fill(ctx, brown, 9, 9 + yOff, 5, 2)
            // Eye
            fill(ctx, NSColor.black, 10, 12 + yOff, 2, 2)
            // Cap
            fill(ctx, red, 3, 14 + yOff, 10, 2)
            fill(ctx, red, 5, 13 + yOff, 10, 2)
        }
    }

    func goombaTexture(frame: Int) -> SKTexture {
        return makeTexture(key: "goomba_\(frame)", width: 16, height: 16) { ctx in
            let brown = NSColor(red: 0.62, green: 0.30, blue: 0.12, alpha: 1.0)
            let dark = NSColor(red: 0.18, green: 0.10, blue: 0.06, alpha: 1.0)
            let skin = NSColor(red: 0.96, green: 0.80, blue: 0.58, alpha: 1.0)
            let white = NSColor.white

            // Feet
            let shift = (frame == 0) ? 0 : 2
            fill(ctx, dark, 2 + shift, 0, 4, 3)
            fill(ctx, dark, 10 - shift, 0, 4, 3)
            // Stem
            fill(ctx, skin, 5, 3, 6, 4)
            // Head
            fill(ctx, brown, 2, 6, 12, 7)
            fill(ctx, brown, 4, 13, 8, 2)
            // Angry eyes
            fill(ctx, white, 4, 8, 3, 3)
            fill(ctx, white, 9, 8, 3, 3)
            fill(ctx, dark, 5, 8, 2, 2)
            fill(ctx, dark, 9, 8, 2, 2)
            fill(ctx, dark, 4, 11, 3, 1)
            fill(ctx, dark, 9, 11, 3, 1)
        }
    }

    func koopaTexture(frame: Int) -> SKTexture {
        return makeTexture(key: "koopa_\(frame)", width: 16, height: 20) { ctx in
            let green = NSColor(red: 0.14, green: 0.72, blue: 0.24, alpha: 1.0)
            let darkGreen = NSColor(red: 0.06, green: 0.42, blue: 0.12, alpha: 1.0)
            let yellow = NSColor(red: 0.98, green: 0.84, blue: 0.26, alpha: 1.0)
            let white = NSColor.white
            let shift = (frame == 0) ? 0 : 1

            // Feet
            fill(ctx, yellow, 2 + shift, 0, 4, 3)
            fill(ctx, yellow, 9 - shift, 0, 4, 3)
            // Shell
            fill(ctx, darkGreen, 3, 3, 11, 10)
            fill(ctx, green, 4, 4, 9, 8)
            fill(ctx, white, 3, 3, 11, 2)
            // Head
            fill(ctx, yellow, 1, 11, 6, 7)
            fill(ctx, white, 2, 14, 2, 3)
            fill(ctx, NSColor.black, 2, 14, 1, 2)
        }
    }

    func bossTexture(frame: Int) -> SKTexture {
        return makeTexture(key: "boss_\(frame)", width: 28, height: 28) { ctx in
            let green = NSColor(red: 0.18, green: 0.56, blue: 0.22, alpha: 1.0)
            let darkGreen = NSColor(red: 0.08, green: 0.30, blue: 0.12, alpha: 1.0)
            let belly = NSColor(red: 0.96, green: 0.82, blue: 0.34, alpha: 1.0)
            let red = NSColor(red: 0.88, green: 0.18, blue: 0.10, alpha: 1.0)
            let white = NSColor.white
            let shift = (frame == 0) ? 0 : 2

            // Feet
            fill(ctx, green, 3 + shift, 0, 7, 5)
            fill(ctx, green, 16 - shift, 0, 7, 5)
            // Spiky shell on back
            fill(ctx, darkGreen, 14, 6, 12, 16)
            fill(ctx, white, 24, 9, 3, 3)
            fill(ctx, white, 24, 15, 3, 3)
            // Body & Belly
            fill(ctx, green, 5, 5, 14, 15)
            fill(ctx, belly, 6, 6, 8, 12)
            // Head
            fill(ctx, green, 2, 16, 12, 10)
            fill(ctx, red, 6, 24, 8, 3) // Hair
            fill(ctx, white, 4, 25, 3, 3) // Horn
            fill(ctx, red, 4, 20, 3, 3) // Eye
            fill(ctx, white, 2, 17, 4, 2) // Teeth
        }
    }

    func flagTexture() -> SKTexture {
        return makeTexture(key: "flag", width: 16, height: 12) { ctx in
            let green = NSColor(red: 0.16, green: 0.82, blue: 0.24, alpha: 1.0)
            let gold = NSColor(red: 1.0, green: 0.88, blue: 0.20, alpha: 1.0)
            fill(ctx, green, 0, 2, 14, 8)
            fill(ctx, green, 14, 4, 2, 4)
            fill(ctx, gold, 4, 4, 4, 4)
        }
    }

    func cloudTexture() -> SKTexture {
        return makeTexture(key: "cloud", width: 32, height: 16) { ctx in
            let white = NSColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 0.92)
            let shade = NSColor(red: 0.84, green: 0.90, blue: 0.98, alpha: 0.92)
            fill(ctx, shade, 2, 1, 28, 6)
            fill(ctx, white, 4, 3, 24, 7)
            fill(ctx, white, 8, 8, 16, 6)
            fill(ctx, white, 12, 12, 8, 3)
        }
    }
}
