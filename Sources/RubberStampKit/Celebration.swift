import AppKit
import Foundation

/// The menu bar icon's "stamp" animation and the sounds that can accompany an approval.
public enum Celebration {
    /// One step of the animation: a symbol, drawn in green or as the normal template icon,
    /// at an opacity, for a while.
    public struct Frame: Equatable, Sendable {
        public let symbol: String
        public let tinted: Bool
        public let opacity: CGFloat
        public let duration: Duration
    }

    /// SF Symbols shown one after another, in green: the seal lifts and comes down, the tick
    /// appears and blinks three times.
    public static let stampSymbols: [String] = [
        "seal", "seal.fill", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
    ]
    public static let frameDuration: Duration = .milliseconds(180)
    /// Steps and length of each half of the dissolve at the end.
    public static let fadeSteps = 4
    public static let fadeStepDuration: Duration = .milliseconds(45)
    public static let tint = NSColor.systemGreen

    /// The whole animation, ending on `normal`, the symbol the menu bar shows afterwards.
    /// Instead of cutting from the green seal to the normal icon, the green fades out and
    /// the normal icon fades in, so neither the colour nor the shape jumps.
    public static func frames(endingOn normal: String) -> [Frame] {
        var frames = stampSymbols.map {
            Frame(symbol: $0, tinted: true, opacity: 1, duration: frameDuration)
        }
        let stamp = stampSymbols.last!
        // Ease out of the green and into the normal icon; neither end repeats a full step.
        for i in 1...fadeSteps {
            let t = CGFloat(i) / CGFloat(fadeSteps + 1)
            frames.append(Frame(symbol: stamp, tinted: true, opacity: 1 - t * t,
                                duration: fadeStepDuration))
        }
        for i in 1...fadeSteps {
            let t = CGFloat(i) / CGFloat(fadeSteps + 1)
            frames.append(Frame(symbol: normal, tinted: false, opacity: 1 - (1 - t) * (1 - t),
                                duration: fadeStepDuration))
        }
        return frames
    }

    /// Point size of the menu bar icon, close to what the system uses for status items.
    public static let iconPointSize: CGFloat = 15

    /// The menu bar icon for `symbol`. Untinted it is a template image, so macOS colours it
    /// for light and dark menu bars; tinted it is drawn in `tint`, keeping the symbol's
    /// cut-outs (such as the tick in `checkmark.seal.fill`) transparent.
    ///
    /// The result holds plain bitmaps at 1x and 2x. A `MenuBarExtra` label rasterises a
    /// vector symbol rep or a draw-on-demand rep badly and shows a smudge instead of the icon.
    public static func menuBarImage(_ symbol: String, tinted: Bool, opacity: CGFloat = 1) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: iconPointSize, weight: .regular)
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: "Rubber Stamp")?
            .withSymbolConfiguration(config) else { return NSImage() }
        let size = base.size
        let image = NSImage(size: size)
        for scale in [1, 2] {
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int((size.width * CGFloat(scale)).rounded(.up)),
                pixelsHigh: Int((size.height * CGFloat(scale)).rounded(.up)),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            rep.size = size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            let rect = NSRect(origin: .zero, size: size)
            base.draw(in: rect, from: .zero, operation: .sourceOver, fraction: opacity)
            if tinted {
                tint.set()
                rect.fill(using: .sourceAtop)
            }
            NSGraphicsContext.restoreGraphicsState()
            image.addRepresentation(rep)
        }
        image.isTemplate = !tinted
        image.accessibilityDescription = "Rubber Stamp"
        return image
    }

    public static let defaultSound = "Pop"

    /// The macOS system sounds (names usable with `NSSound(named:)`), sorted.
    public static func availableSounds(in directory: String = "/System/Library/Sounds") -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? []
        return Set(files.filter { !$0.hasPrefix(".") }.map { ($0 as NSString).deletingPathExtension }).sorted()
    }

    /// The saved sound if it still exists, else the default, else the first available.
    public static func resolveSound(_ saved: String?, available: [String]) -> String? {
        if let saved, available.contains(saved) { return saved }
        if available.contains(defaultSound) { return defaultSound }
        return available.first
    }
}
