import Cocoa
import Foundation

// Renders a crisp 1024x1024 pixel-art style macOS icon for Super Mario Mac
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: size * 4,
    space: colorSpace,
    bitmapInfo: bitmapInfo
) else {
    fatalError("Failed to create CGContext")
}

// Background rounded square (macOS icon squircle feel)
let bgRect = CGRect(x: 48, y: 48, width: 928, height: 928)
let bgPath = CGPath(roundedRect: bgRect, cornerWidth: 200, cornerHeight: 200, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

// Vibrant sky gradient
let gradientColors = [
    NSColor(red: 0.16, green: 0.44, blue: 0.96, alpha: 1.0).cgColor,
    NSColor(red: 0.42, green: 0.72, blue: 1.00, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 48), end: CGPoint(x: 512, y: 976), options: [])
}

// Pixel helper on a 32x32 grid centered in the icon
let gridOriginX: CGFloat = 128
let gridOriginY: CGFloat = 128
let px: CGFloat = 24 // 32 * 24 = 768

func pFill(_ color: NSColor, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
    ctx.setFillColor(color.cgColor)
    ctx.fill(CGRect(
        x: gridOriginX + CGFloat(x) * px,
        y: gridOriginY + CGFloat(y) * px,
        width: CGFloat(w) * px,
        height: CGFloat(h) * px
    ))
}

// Ground strip at bottom
let grass = NSColor(red: 0.20, green: 0.74, blue: 0.26, alpha: 1.0)
let grassHi = NSColor(red: 0.44, green: 0.90, blue: 0.42, alpha: 1.0)
let dirt = NSColor(red: 0.62, green: 0.34, blue: 0.16, alpha: 1.0)
ctx.setFillColor(dirt.cgColor)
ctx.fill(CGRect(x: 48, y: 48, width: 928, height: 150))
ctx.setFillColor(grass.cgColor)
ctx.fill(CGRect(x: 48, y: 170, width: 928, height: 48))
ctx.setFillColor(grassHi.cgColor)
ctx.fill(CGRect(x: 48, y: 206, width: 928, height: 14))

// Draw a classic Super Mushroom + Red Cap badge centered
let dark = NSColor(red: 0.12, green: 0.08, blue: 0.06, alpha: 1.0)
let red = NSColor(red: 0.92, green: 0.16, blue: 0.14, alpha: 1.0)
let redDark = NSColor(red: 0.68, green: 0.08, blue: 0.08, alpha: 1.0)
let white = NSColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 1.0)
let skin = NSColor(red: 0.99, green: 0.84, blue: 0.62, alpha: 1.0)
let gold = NSColor(red: 1.0, green: 0.84, blue: 0.14, alpha: 1.0)

// Shadow under mushroom
ctx.setFillColor(NSColor(white: 0, alpha: 0.22).cgColor)
ctx.fillEllipse(in: CGRect(x: 280, y: 182, width: 464, height: 54))

// Mushroom outline (16x16 logical sprite scaled 2x on our 32x32 grid, offset by (0, 3))
func mFill(_ color: NSColor, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
    pFill(color, x * 2, y * 2 + 4, w * 2, h * 2)
}

// Black pixel outline
mFill(dark, 4, 0, 8, 7)
mFill(dark, 1, 6, 14, 7)
mFill(dark, 2, 13, 12, 2)
mFill(dark, 4, 15, 8, 1)

// Stem
mFill(skin, 5, 1, 6, 6)
mFill(dark, 6, 3, 1, 3)
mFill(dark, 9, 3, 1, 3)

// Cap
mFill(red, 2, 7, 12, 6)
mFill(red, 3, 13, 10, 2)
mFill(redDark, 2, 7, 12, 1)

// White spots
mFill(white, 3, 9, 3, 3)
mFill(white, 10, 9, 3, 3)
mFill(white, 6, 12, 4, 2)

// Floating golden coin top-right
pFill(dark, 25, 23, 5, 7)
pFill(gold, 26, 24, 3, 5)
pFill(white, 26, 25, 1, 3)

// Subtle inner gloss border
ctx.restoreGState()
ctx.setStrokeColor(NSColor(white: 1.0, alpha: 0.28).cgColor)
ctx.setLineWidth(12)
ctx.addPath(bgPath)
ctx.strokePath()

guard let cgImage = ctx.makeImage() else {
    fatalError("Failed to create CGImage")
}

let rep = NSBitmapImageRep(cgImage: cgImage)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fatalError("Failed to encode PNG")
}

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
try pngData.write(to: URL(fileURLWithPath: outPath))
print("Icono generado en: \(outPath)")
