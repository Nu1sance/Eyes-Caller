#!/usr/bin/env swift
import AppKit

// Run with Swift on macOS after editing either SVG in Assets.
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

guard let appIcon = NSImage(contentsOf: assets.appendingPathComponent("AppIcon.svg")),
      appIcon.isValid, appIcon.size == NSSize(width: 1024, height: 1024),
      let binoculars = NSImage(contentsOf: assets.appendingPathComponent("MenuBarIcon.svg")),
      binoculars.isValid else {
    fatalError("Expected a 1024 × 1024 AppIcon.svg and a valid MenuBarIcon.svg in Assets")
}

// The SVG already includes the rounded tile and the transparent macOS margins.
try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let pixels = points * scale
        let suffix = scale == 1 ? "" : "@2x"
        let file = icons.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        let data = try png(size: pixels) {
            appIcon.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        }
        try data.write(to: file, options: .atomic)
        if pixels == 1024 {
            try data.write(to: assets.appendingPathComponent("AppIcon.png"), options: .atomic)
        }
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
