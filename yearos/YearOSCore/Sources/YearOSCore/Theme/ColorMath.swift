import Foundation

/// An sRGB color with components in 0...1.
public struct RGBA: Sendable, Hashable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
        self.alpha = min(max(alpha, 0), 1)
    }
}

public enum ColorMath {
    /// Parses `#RGB`, `#RGBA`, `#RRGGBB` or `#RRGGBBAA` (the `#` is optional).
    public static func parse(_ hex: String) -> RGBA? {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.allSatisfy({ $0.isHexDigit }) else { return nil }
        if s.count == 3 || s.count == 4 {
            s = s.map { "\($0)\($0)" }.joined()
        }
        guard s.count == 6 || s.count == 8, let value = UInt64(s, radix: 16) else { return nil }
        if s.count == 6 {
            return RGBA(red: Double((value >> 16) & 0xFF) / 255,
                        green: Double((value >> 8) & 0xFF) / 255,
                        blue: Double(value & 0xFF) / 255)
        }
        return RGBA(red: Double((value >> 24) & 0xFF) / 255,
                    green: Double((value >> 16) & 0xFF) / 255,
                    blue: Double((value >> 8) & 0xFF) / 255,
                    alpha: Double(value & 0xFF) / 255)
    }

    public static func isValidHex(_ hex: String) -> Bool { parse(hex) != nil }

    /// `#RRGGBB`, or `#RRGGBBAA` when the color is not opaque.
    public static func hex(_ color: RGBA) -> String {
        func byte(_ v: Double) -> String {
            let b = Int((v * 255).rounded())
            let s = String(b, radix: 16, uppercase: true)
            return s.count == 1 ? "0" + s : s
        }
        let base = "#" + byte(color.red) + byte(color.green) + byte(color.blue)
        return color.alpha < 0.999 ? base + byte(color.alpha) : base
    }

    /// Normalizes any valid hex string to uppercase `#RRGGBB[AA]`.
    public static func normalizedHex(_ hex: String) -> String? {
        parse(hex).map { self.hex($0) }
    }

    /// WCAG 2.x relative luminance.
    public static func luminance(_ c: RGBA) -> Double {
        func channel(_ v: Double) -> Double {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(c.red) + 0.7152 * channel(c.green) + 0.0722 * channel(c.blue)
    }

    /// WCAG contrast ratio, 1...21. Invalid colors return 1.
    public static func contrast(_ a: String, _ b: String) -> Double {
        guard let ca = parse(a), let cb = parse(b) else { return 1 }
        let la = luminance(ca), lb = luminance(cb)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    public static func mix(_ a: String, _ b: String, amount t: Double) -> String {
        guard let ca = parse(a), let cb = parse(b) else { return a }
        let k = min(max(t, 0), 1)
        return hex(RGBA(red: ca.red + (cb.red - ca.red) * k,
                        green: ca.green + (cb.green - ca.green) * k,
                        blue: ca.blue + (cb.blue - ca.blue) * k,
                        alpha: ca.alpha + (cb.alpha - ca.alpha) * k))
    }

    public static func lighten(_ hex: String, by amount: Double) -> String { mix(hex, "#FFFFFF", amount: amount) }
    public static func darken(_ hex: String, by amount: Double) -> String { mix(hex, "#000000", amount: amount) }

    /// Black or white, whichever reads better on `background`.
    public static func readableInk(on background: String) -> String {
        contrast("#FFFFFF", background) >= contrast("#111111", background) ? "#FFFFFF" : "#111111"
    }
}
