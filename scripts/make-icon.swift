// Draws the app icon: an SF Symbol in white on a rounded gradient tile, written as .icns.
// Usage: swift scripts/make-icon.swift <symbol> <top hex> <bottom hex> <out.icns> [symbol layer hex ...]
// Extra colours paint the symbol's layers in order (for example the checkmark of checkmark.seal.fill);
// without them the whole symbol is white.
import AppKit

let args = CommandLine.arguments
guard args.count >= 5 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <symbol> <top hex> <bottom hex> <out.icns>\n".utf8))
    exit(2)
}
let (symbol, top, bottom, out) = (args[1], color(args[2]), color(args[3]), URL(fileURLWithPath: args[4]))
let palette = args.count > 5 ? args[5...].map(color) + [.white] : [NSColor.white]

func color(_ hex: String) -> NSColor {
    let v = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
    return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                   blue: CGFloat(v & 0xFF) / 255, alpha: 1)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px)
    // macOS icon grid: the tile is 824/1024 of the canvas, corner radius about 185/1024.
    let tile = NSRect(x: s * 100 / 1024, y: s * 100 / 1024, width: s * 824 / 1024, height: s * 824 / 1024)
    let path = NSBezierPath(roundedRect: tile, xRadius: s * 185 / 1024, yRadius: s * 185 / 1024)
    NSShadow().then { $0.shadowColor = NSColor(white: 0, alpha: 0.3); $0.shadowBlurRadius = s * 12 / 1024
        $0.shadowOffset = NSSize(width: 0, height: -s * 6 / 1024); $0.set() }
    top.setFill(); path.fill()
    NSShadow().set()
    NSGradient(starting: top, ending: bottom)!.draw(in: path, angle: -90)

    let config = NSImage.SymbolConfiguration(pointSize: s * 440 / 1024, weight: .semibold)
        .applying(.init(paletteColors: palette))
    if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(config) {
        let size = image.size
        image.draw(in: NSRect(x: tile.midX - size.width / 2, y: tile.midY - size.height / 2,
                              width: size.width, height: size.height))
    } else {
        FileHandle.standardError.write(Data("unknown SF Symbol \(symbol)\n".utf8)); exit(1)
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

extension NSShadow { func then(_ f: (NSShadow) -> Void) { f(self) } }

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try render(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try render(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try p.run(); p.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)
exit(p.terminationStatus)
