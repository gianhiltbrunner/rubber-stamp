import AppKit
import Foundation
import Testing
@testable import RubberStampKit

@Suite("Approval sound and animation")
struct CelebrationTests {
    @Test("Every animation frame is a real SF Symbol, so the icon never goes blank")
    func framesExist() {
        for normal in ["checkmark.seal", "checkmark.seal.fill"] {
            for frame in Celebration.frames(endingOn: normal) {
                #expect(NSImage(systemSymbolName: frame.symbol, accessibilityDescription: nil) != nil,
                        "\(frame.symbol)")
            }
        }
    }

    @Test("Animation stays short", arguments: ["checkmark.seal", "checkmark.seal.fill"])
    func animationLength(normal: String) {
        let total = Celebration.frames(endingOn: normal).map(\.duration)
            .reduce(Duration.zero, +)
        #expect(total >= .milliseconds(1500))
        #expect(total <= .seconds(2))
    }

    @Test("The end dissolves: green fades out, then the normal icon fades in towards full",
          arguments: ["checkmark.seal", "checkmark.seal.fill"])
    func smoothEnd(normal: String) {
        let frames = Celebration.frames(endingOn: normal)
        let green = frames.filter(\.tinted)
        let fadeOut = green.drop { $0.opacity == 1 }
        let fadeIn = frames.filter { !$0.tinted }
        #expect(green.last?.symbol == "checkmark.seal.fill")
        #expect(fadeOut.count >= 3)
        #expect(zip(fadeOut, fadeOut.dropFirst()).allSatisfy { $0.opacity > $1.opacity })
        #expect(fadeIn.count >= 3)
        #expect(fadeIn.allSatisfy { $0.symbol == normal })
        #expect(zip(fadeIn, fadeIn.dropFirst()).allSatisfy { $0.opacity < $1.opacity })
        // The fade-in leads into the normal icon at full opacity without a big final jump.
        #expect(fadeIn.last!.opacity > 0.9 && fadeIn.last!.opacity < 1)
        #expect(frames.last == fadeIn.last)
    }

    @Test("Opacity scales how much of the icon is painted")
    func opacityScales() {
        func alphaSum(_ opacity: CGFloat) -> Int {
            let (px, n) = pixels(Celebration.menuBarImage("checkmark.seal.fill", tinted: true,
                                                          opacity: opacity))
            return (0..<n).reduce(0) { $0 + Int(px[$1 * 4 + 3]) }
        }
        let full = alphaSum(1), half = alphaSum(0.5)
        #expect(half > full * 4 / 10 && half < full * 6 / 10)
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

    @Test("Icon is plain bitmaps at 1x and 2x, which the menu bar draws without smudging",
          arguments: [false, true])
    func bitmapBacked(tinted: Bool) {
        let image = Celebration.menuBarImage("checkmark.seal", tinted: tinted)
        let reps = image.representations
        #expect(reps.count == 2)
        #expect(reps.allSatisfy { $0 is NSBitmapImageRep })
        #expect(Set(reps.map(\.pixelsWide)) == [Int(image.size.width.rounded(.up)),
                                                 Int((image.size.width * 2).rounded(.up))])
        let (px, n) = pixels(image)
        #expect((0..<n).filter { px[$0 * 4 + 3] > 200 }.count > 50)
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
