import AppKit
import Foundation
import Testing
@testable import RubberStampKit

@Suite("Approval sound and animation")
struct CelebrationTests {
    @Test("Every animation frame is a real SF Symbol, so the icon never goes blank")
    func framesExist() {
        for name in Celebration.frames {
            #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "\(name)")
        }
    }

    @Test("Animation ends on the approved seal and stays short")
    func animationShape() {
        #expect(Celebration.frames.last == "checkmark.seal.fill")
        let total = Celebration.frameDuration * Celebration.frames.count
        #expect(total >= .milliseconds(1500))
        #expect(total <= .seconds(2))
    }

    /// Renders an image into RGBA pixels for inspection.
    func pixels(_ image: NSImage) -> (rgba: [UInt8], count: Int) {
        let w = Int(image.size.width * 2), h = Int(image.size.height * 2)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: w * 4, bitsPerPixel: 32)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: w, height: h))
        NSGraphicsContext.restoreGraphicsState()
        return (Array(UnsafeBufferPointer(start: rep.bitmapData!, count: w * h * 4)), w * h)
    }

    @Test("Normal icon is a template, so it follows light and dark menu bars")
    func normalIsTemplate() {
        #expect(Celebration.menuBarImage("checkmark.seal.fill", tinted: false).isTemplate)
    }

    @Test("Animation frames are drawn in green")
    func framesAreGreen() {
        let image = Celebration.menuBarImage("checkmark.seal.fill", tinted: true)
        #expect(!image.isTemplate)
        let (px, n) = pixels(image)
        var opaque = 0, green = 0
        for i in 0..<n where px[i * 4 + 3] > 200 {
            opaque += 1
            if px[i * 4 + 1] > px[i * 4] + 40 && px[i * 4 + 1] > px[i * 4 + 2] + 40 { green += 1 }
        }
        #expect(opaque > 50)
        #expect(green == opaque)
    }

    @Test("Green filled seal keeps the tick cut out")
    func tickVisible() {
        func opaque(_ symbol: String) -> Int {
            let (px, n) = pixels(Celebration.menuBarImage(symbol, tinted: true))
            return (0..<n).filter { px[$0 * 4 + 3] > 200 }.count
        }
        // With the tick knocked out, fewer pixels are painted than for the plain filled seal.
        #expect(opaque("checkmark.seal.fill") < opaque("seal.fill"))
    }

    @Test("System sounds are found and the default one exists")
    func systemSounds() {
        let sounds = Celebration.availableSounds()
        #expect(sounds.contains(Celebration.defaultSound))
        #expect(sounds == sounds.sorted())
        #expect(NSSound(named: NSSound.Name(Celebration.defaultSound)) != nil)
    }

    @Test("A saved sound that no longer exists falls back to the default")
    func resolve() {
        let available = ["Glass", "Pop", "Tink"]
        #expect(Celebration.resolveSound("Glass", available: available) == "Glass")
        #expect(Celebration.resolveSound("Gone", available: available) == "Pop")
        #expect(Celebration.resolveSound(nil, available: available) == "Pop")
        #expect(Celebration.resolveSound(nil, available: ["Tink"]) == "Tink")
        #expect(Celebration.resolveSound(nil, available: []) == nil)
    }

    @Test("Sound list ignores hidden files and extensions")
    func listing() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for f in ["B.aiff", "A.caf", ".DS_Store"] {
            FileManager.default.createFile(atPath: dir.appendingPathComponent(f).path, contents: Data())
        }
        #expect(Celebration.availableSounds(in: dir.path) == ["A", "B"])
    }
}
