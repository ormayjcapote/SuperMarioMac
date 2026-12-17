import Cocoa
import Foundation

let srcPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "/Users/ormayjimenez/.gemini/antigravity/brain/c3faafeb-d087-41c4-8a00-4afa70f50f25/icon_apple_raw_v2_1797541141558.jpg"
let outPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "icon_1024.png"

guard let img = NSImage(contentsOfFile: srcPath),
      let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fatalError("Failed to load source image at \(srcPath)")
}

let w = cg.width
let h = cg.height
let insetX = Int(Double(w) * 0.162)
let insetY = Int(Double(h) * 0.162)
let cropRect = CGRect(x: insetX, y: insetY, width: w - insetX * 2, height: h - insetY * 2)
guard let cropped = cg.cropping(to: cropRect) else {
    fatalError("Failed to crop squircle")
}

let outSize = 1024
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil,
    width: outSize,
    height: outSize,
    bitsPerComponent: 8,
    bytesPerRow: outSize * 4,
    space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Failed to create CGContext")
}

ctx.interpolationQuality = .high
ctx.setShouldAntialias(true)

// Apple HIG macOS icon grid: 824x824 squircle centered in 1024x1024
let iconRect = CGRect(x: 100, y: 100, width: 824, height: 824)
let path = CGPath(roundedRect: iconRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Soft Apple Dock drop shadow
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 32, color: NSColor(white: 0, alpha: 0.32).cgColor)
ctx.setFillColor(NSColor.black.cgColor)
ctx.addPath(path)
ctx.fillPath()
ctx.restoreGState()

// Clip to squircle and draw cropped artwork
ctx.saveGState()
ctx.addPath(path)
ctx.clip()
ctx.draw(cropped, in: iconRect)
ctx.restoreGState()

guard let outCG = ctx.makeImage() else { fatalError("Failed to make output image") }
let rep = NSBitmapImageRep(cgImage: outCG)
guard let data = rep.representation(using: .png, properties: [:]) else { fatalError("Failed to encode PNG") }
try data.write(to: URL(fileURLWithPath: outPath))
print("Apple HIG icon written to: \(outPath)")
