import AppKit
import Foundation

/// The menu bar icon's "stamp" animation and the sounds that can accompany an approval.
public enum Celebration {
    /// SF Symbols shown one after another, in green: the seal lifts and comes down, the tick
    /// appears, blinks three times and holds briefly before the normal icon returns.
    public static let frames: [String] = [
        "seal", "seal.fill", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
        "checkmark.seal", "checkmark.seal.fill",
        "checkmark.seal.fill",
    ]
    public static let frameDuration: Duration = .milliseconds(200)
    public static let tint = NSColor.systemGreen

    /// Point size of the menu bar icon, close to what the system uses for status items.
    public static let iconPointSize: CGFloat = 15

    /// The menu bar icon for `symbol`. Untinted it is a template image, so macOS colours it
    /// for light and dark menu bars; tinted it is drawn in `tint`, keeping the symbol's
    /// cut-outs (such as the tick in `checkmark.seal.fill`) transparent.
    public static func menuBarImage(_ symbol: String, tinted: Bool) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: iconPointSize, weight: .regular)
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: "Rubber Stamp")?
            .withSymbolConfiguration(config) else { return NSImage() }
        guard tinted else {
            base.isTemplate = true
            return base
        }
        let image = NSImage(size: base.size, flipped: false) { rect in
            base.draw(in: rect)
            tint.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        image.isTemplate = false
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
