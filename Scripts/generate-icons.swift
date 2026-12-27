#!/usr/bin/env swift
import AppKit

// Run with Swift on macOS after replacing the full-bleed portrait or menu glyph.
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let assets = root.appendingPathComponent("Assets")
let icons = assets.appendingPathComponent("AppIcon.iconset")
let resources = root.appendingPathComponent("Sources/EyesCaller/Resources")

func png(size: Int, draw: () -> Void) throws -> Data {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw CocoaError(.fileWriteUnknown)
    }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    draw()
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return data
}

guard let portrait = NSImage(contentsOf: assets.appendingPathComponent("AppIconArtwork.png")),
      portrait.isValid, portrait.size.width == portrait.size.height,
      let binoculars = NSImage(contentsOf: assets.appendingPathComponent("MenuBarIcon.svg")),
      binoculars.isValid else {
    fatalError("Expected a square AppIconArtwork.png and a valid MenuBarIcon.svg in Assets")
}

// A single 1024 px master keeps the mask and the soft contact shadow consistent.
let master = try png(size: 1024) {
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let mask = NSBezierPath(roundedRect: tile, xRadius: 190, yRadius: 190)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowOffset = NSSize(width: 0, height: -16)
    shadow.shadowBlurRadius = 24
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.24)
    shadow.set()
    NSColor.black.setFill()
    mask.fill()
    NSGraphicsContext.restoreGraphicsState()
    mask.addClip()
    portrait.draw(in: tile)
    NSColor.white.withAlphaComponent(0.35).setStroke()
    mask.lineWidth = 5
    mask.stroke()
}
try master.write(to: assets.appendingPathComponent("AppIcon.png"), options: .atomic)
guard let image = NSImage(data: master) else { fatalError("Invalid icon master") }
try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let pixels = points * scale
        let suffix = scale == 1 ? "" : "@2x"
        let file = icons.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        let data = pixels == 1024 ? master : try png(size: pixels) {
            image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        }
        try data.write(to: file, options: .atomic)
    }
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", "-o", resources.appendingPathComponent("AppIcon.icns").path, icons.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { exit(iconutil.terminationStatus) }

let menu = try png(size: 36) {
    binoculars.draw(in: NSRect(x: 0, y: 0, width: 36, height: 36))
}
try menu.write(to: resources.appendingPathComponent("MenuBarIcon.png"), options: .atomic)
