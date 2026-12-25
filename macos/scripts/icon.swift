// Generate the app icon with swift scripts/icon.swift <output.icns>
import AppKit

func draw(_ pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = NSSize(width: 1024, height: 1024)
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: NSColor(srgbRed: 0.09, green: 0.10, blue: 0.14, alpha: 1), ending: NSColor(srgbRed: 0.20, green: 0.22, blue: 0.29, alpha: 1))!.draw(in: tile, angle: 90)
    let bars: [(CGFloat, NSColor)] = [(0.45, .white), (0.85, NSColor(srgbRed: 1, green: 0.58, blue: 0.16, alpha: 1)), (0.65, .white), (0.2, NSColor(srgbRed: 0.25, green: 0.82, blue: 0.42, alpha: 1))]
    for (index, (level, color)) in bars.enumerated() {
        let frame = NSRect(x: 257 + CGFloat(index) * 140, y: 272, width: 90, height: 480), shape = NSBezierPath(roundedRect: frame, xRadius: 45, yRadius: 45)
        color.withAlphaComponent(0.2).setFill()
        shape.fill()
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        color.setFill()
        NSBezierPath(roundedRect: NSRect(x: frame.minX, y: frame.minY, width: 90, height: 480 * level), xRadius: 45, yRadius: 45).fill()
        NSGraphicsContext.restoreGraphicsState()
    }
    return bitmap.representation(using: .png, properties: [:])!
}

let output = CommandLine.arguments[1]
let folder = NSTemporaryDirectory() + "QuotaKite-\(UUID().uuidString).iconset"
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: URL(fileURLWithPath: folder + "/icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: URL(fileURLWithPath: folder + "/icon_\(size)x\(size)@2x.png"))
}
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", folder, "-o", output]
try tool.run()
tool.waitUntilExit()
try FileManager.default.removeItem(atPath: folder)
exit(tool.terminationStatus)
