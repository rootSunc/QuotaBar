// Render the same artwork at each native size with make -C macos icon.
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
    // The 1024-point drawing grid should not affect the PNGs' physical size.
    bitmap.size = NSSize(width: pixels, height: pixels)
    return bitmap.representation(using: .png, properties: [:])!
}

// Windows ICO files use a directory followed by one PNG per size.
func windowsIcon(_ sizes: [Int], images: [Int: Data]) -> Data {
    var file = Data()
    func write<T: FixedWidthInteger>(_ value: T) {
        withUnsafeBytes(of: value.littleEndian) { file.append(contentsOf: $0) }
    }
    write(UInt16(0))
    write(UInt16(1))
    write(UInt16(sizes.count))
    var offset = 6 + 16 * sizes.count
    for size in sizes {
        let edge = UInt8(size == 256 ? 0 : size)
        file.append(contentsOf: [edge, edge, 0, 0])
        write(UInt16(1))
        write(UInt16(32))
        write(UInt32(images[size]!.count))
        write(UInt32(offset))
        offset += images[size]!.count
    }
    for size in sizes { file.append(images[size]!) }
    return file
}

let outputs = CommandLine.arguments.dropFirst().map { URL(fileURLWithPath: $0) }
guard outputs.count == 3 else {
    print("Usage: swift icon.swift <app.icns> <app.ico> <icon.png>")
    exit(1)
}
let windows = [16, 20, 24, 32, 40, 48, 64, 256]
let sizes = windows + [128, 512, 1024]
let images = Dictionary(uniqueKeysWithValues: sizes.map { ($0, draw($0)) })
let folder = FileManager.default.temporaryDirectory.appendingPathComponent("QuotaKite-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
for size in [16, 32, 128, 256, 512] {
    try images[size]!.write(to: folder.appendingPathComponent("icon_\(size)x\(size).png"))
    try images[size * 2]!.write(to: folder.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", folder.path, "-o", outputs[0].path]
try tool.run()
tool.waitUntilExit()
guard tool.terminationStatus == 0 else { throw CocoaError(.fileWriteUnknown) }
try windowsIcon(windows, images: images).write(to: outputs[1], options: .atomic)
try images[256]!.write(to: outputs[2], options: .atomic)
