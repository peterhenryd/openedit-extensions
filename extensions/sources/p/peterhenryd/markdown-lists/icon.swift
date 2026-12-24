// Draws Markdown Lists's icon, icon.png, on OpenEdit's own obsidian tile with its
// ember light: `swift icon.swift`, here. It's a 512 px PNG, which goes in
// the package too.

import AppKit

let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let size: CGFloat = 512
// On the macOS icon grid, as OpenEdit's is: a 412 px tile, centred.
let tile = NSRect(x: 50, y: 50, width: 412, height: 412)
let corner: CGFloat = 92

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Draws the icon: the tile, its light centred at `light` (in the tile's
/// top-left coordinates), then `glyph`, and writes icon.png beside this.
func icon(light: NSPoint, glyph: () -> Void) {
    let canvas = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    // Drawn top down, as the app's icon is: flipped, so text is too.
    let bitmap = NSGraphicsContext(bitmapImageRep: canvas)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: bitmap.cgContext, flipped: true)
    let flip = NSAffineTransform()
    flip.translateX(by: 0, yBy: size)
    flip.scaleX(by: 1, yBy: -1)
    flip.concat()

    let shape = NSBezierPath(roundedRect: tile, xRadius: corner, yRadius: corner)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.5)
    shadow.shadowOffset = NSSize(width: 0, height: 7)
    shadow.shadowBlurRadius = 16
    shadow.set()
    NSColor.black.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    // Obsidian: lit faintly from above, falling away to black.
    NSGradient(colors: [color(0x1C1A20), color(0x0E0D11), color(0x050406)],
               atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
        .draw(in: shape, relativeCenterPosition: NSPoint(x: 0, y: 0.64))
    // The ember's warmth, the only light there is.
    let ember = NSGradient(
        colors: [color(0x9A3420, 0.42), color(0x7A2418, 0.22), color(0x5A1A14, 0.07),
                 color(0x5A1A14, 0)],
        atLocations: [0, 0.35, 0.7, 1], colorSpace: .sRGB)!
    ember.draw(fromCenter: light, radius: 0, toCenter: light, radius: 230, options: [])
    // The rim, catching the light along the top.
    NSGradient(colors: [NSColor(white: 1, alpha: 0.10), NSColor(white: 1, alpha: 0)])!
        .draw(in: NSRect(x: tile.minX, y: tile.minY, width: tile.width, height: 140), angle: 90)
    glyph()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    let png = canvas.representation(using: .png, properties: [:])!
    try! png.write(to: here.appendingPathComponent("icon.png"))
    print("Wrote icon.png")
}

/// A caret's glow: the ember, bright at its heart.
func glow(at point: NSPoint, radius: CGFloat) {
    NSGradient(colors: [color(0xE0603F, 0.55), color(0xE0603F, 0)])!
        .draw(fromCenter: point, radius: 0, toCenter: point, radius: radius, options: [])
}

// Markdown Lists: three items, the last one just begun, with the ember of
// a caret after its bullet.
icon(light: NSPoint(x: 200, y: 340)) {
    let rows: [(y: CGFloat, length: CGFloat, alpha: CGFloat)] = [
        (166, 170, 0.9), (246, 130, 0.7),
    ]
    for row in rows {
        NSColor(white: 1, alpha: row.alpha).setFill()
        NSBezierPath(ovalIn: NSRect(x: 136, y: row.y - 18, width: 36, height: 36)).fill()
        NSBezierPath(roundedRect: NSRect(x: 206, y: row.y - 18, width: row.length, height: 36),
                     xRadius: 18, yRadius: 18).fill()
    }
    // The new item: its bullet, and the caret after it.
    NSColor(white: 1, alpha: 0.5).setFill()
    NSBezierPath(ovalIn: NSRect(x: 136, y: 326 - 18, width: 36, height: 36)).fill()
    glow(at: NSPoint(x: 220, y: 326), radius: 70)
    let caret = NSBezierPath(roundedRect: NSRect(x: 206, y: 326 - 34, width: 22, height: 68),
                             xRadius: 11, yRadius: 11)
    NSGradient(colors: [color(0xE0603F), color(0x8E2418)])!.draw(in: caret, angle: -90)
}
