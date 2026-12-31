import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("usage: MakeIcon.swift icon-1024.png AppIcon.icns [AppIcon.appiconset]\n", stderr)
    exit(1)
}
let sourceURL = URL(fileURLWithPath: args[1])
let dest = URL(fileURLWithPath: args[2])
guard let source = NSImage(contentsOf: sourceURL),
      let sourceRep = NSBitmapImageRep(data: try Data(contentsOf: sourceURL)) else {
    fputs("missing icon source\n", stderr)
    exit(1)
}

func writePNG(size: Int, to url: URL) throws {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw NSError(domain: "MakeIcon", code: 1)
    }
    bitmap.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSColor.black.setFill()
    NSRect(x: 0, y: 0, width: size, height: size).fill()
    source.draw(
        in: NSRect(x: 0, y: 0, width: size, height: size),
        from: NSRect(x: 0, y: 0, width: sourceRep.pixelsWide, height: sourceRep.pixelsHigh),
        operation: .copy,
        fraction: 1
    )
    NSGraphicsContext.restoreGraphicsState()
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "MakeIcon", code: 2)
    }
    try png.write(to: url)
}

let iconset = dest.deletingLastPathComponent().appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16), ("diana.k@example.org", 32),
    ("icon_32x32.png", 32), ("bob.m@example.net", 64),
    ("icon_128x128.png", 128), ("julia.r@example.org", 256),
    ("icon_256x256.png", 256), ("wendy.h@example.net", 512),
    ("icon_512x512.png", 512), ("walt.e@example.net", 1024)
]

for (name, size) in sizes {
    try writePNG(size: size, to: iconset.appendingPathComponent(name))
}

if args.count >= 4 {
    let appiconset = URL(fileURLWithPath: args[3])
    try FileManager.default.createDirectory(at: appiconset, withIntermediateDirectories: true)
    for (name, _) in sizes {
        let target = appiconset.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.copyItem(at: iconset.appendingPathComponent(name), to: target)
    }
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconset.path, "-o", dest.path]
try proc.run()
proc.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)
if proc.terminationStatus != 0 { exit(proc.terminationStatus) }
