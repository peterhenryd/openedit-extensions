// Draws Emacs Keys's icon, icon.png, on OpenEdit's own obsidian tile with its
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

// Emacs Keys: the ⌃K keycap, lit from below by an ember.
icon(light: NSPoint(x: 256, y: 330)) {
    let cap = NSRect(x: 136, y: 150, width: 240, height: 212)
    let path = NSBezierPath(roundedRect: cap, xRadius: 40, yRadius: 40)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.6)
    shadow.shadowOffset = NSSize(width: 0, height: 10)
    shadow.shadowBlurRadius = 18
    shadow.set()
    color(0x17151A).setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: [color(0x2A262E), color(0x141216)])!.draw(in: path, angle: 90)
    NSColor(white: 1, alpha: 0.09).setStroke()
    path.lineWidth = 2
    path.stroke()

    let text = NSAttributedString(
        string: "⌃K",
        attributes: [
            .font: NSFont.systemFont(ofSize: 104, weight: .semibold),
            .foregroundColor: NSColor(white: 1, alpha: 0.92),
        ])
    let measured = text.size()
    text.draw(at: NSPoint(x: cap.midX - measured.width / 2, y: cap.midY - measured.height / 2))
    // The ember under the key, where the caret would be.
    glow(at: NSPoint(x: 256, y: 392), radius: 60)
    let caret = NSBezierPath(roundedRect: NSRect(x: 216, y: 386, width: 80, height: 14),
                             xRadius: 7, yRadius: 7)
    NSGradient(colors: [color(0xE0603F), color(0x8E2418)])!.draw(in: caret, angle: 90)
}
