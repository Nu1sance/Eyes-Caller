import AppKit
import SwiftUI

// A calm garden by day and a deep teal moonlit garden by night. Every shared
// surface uses semantic colors so sheets, controls and reminders change as one.
enum GardenTheme {
    static let adaptive = Palette()
    static let leaf = adaptive.leaf
    static let fern = adaptive.fern
    static let ink = adaptive.ink
    static let mutedInk = adaptive.mutedInk
    static let sunlight = adaptive.sunlight
    static let surface = adaptive.surface
    static let surfaceStrong = adaptive.surfaceStrong
    static let border = adaptive.border
    static let buttonText = adaptive.buttonText
    static let mint = Color.adaptive(light: 0xDCEFE0, dark: 0x203A34)
    static let sky = Color.adaptive(light: 0xCDE9EA, dark: 0x25434A)
    static let subtleBorder = Color.adaptive(
        light: 0xFFFFFF,
        dark: 0x83A99B,
        lightAlpha: 0.52,
        darkAlpha: 0.14
    )
    static let timeFieldBackground = Color(hex: 0xFFFFFF)
    static let timeFieldText = Color(hex: 0x29483B)
    static let shadow = Color.adaptive(
        light: 0x3F6955,
        dark: 0x000000,
        lightAlpha: 0.12,
        darkAlpha: 0.34
    )

    // Panels and sheets use native adaptive colors. The main window resolves
    // both endpoints explicitly so changing NSAppearance can't skip the fade.
    struct Palette: Equatable {
        let night: Double?

        init(night: Double? = nil) {
            self.night = night.map { min(1, max(0, $0)) }
        }

        private func mix(light: UInt, dark: UInt, lightAlpha: Double = 1,
                         darkAlpha: Double = 1, foreground: Bool = false) -> Color {
            guard let night else {
                return .adaptive(light: light, dark: dark, lightAlpha: lightAlpha, darkAlpha: darkAlpha)
            }
            // Strengthen contrast just before the text changes polarity. Keep
            // the low-contrast crossing shorter than the wall transition.
            let x = foreground ? min(1, max(0, (night - 0.43) / 0.14)) : night
            let t = x * x * (3 - 2 * x)
            let contrast = foreground ? 0.42 * pow(sin(.pi * night), 4) : 0
            func channel(_ shift: Int) -> Double {
                let a = Double((light >> shift) & 0xff)
                let b = Double((dark >> shift) & 0xff)
                let base = (a + (b - a) * t) / 255
                let emphasis = light < dark ? t : 1 - t
                return base + (emphasis - base) * contrast
            }
            return Color(.sRGB, red: channel(16), green: channel(8), blue: channel(0),
                         opacity: lightAlpha + (darkAlpha - lightAlpha) * t)
        }

        var mist: Color { mix(light: 0xF5FAF4, dark: 0x0D1C1A) }
        var leaf: Color { mix(light: 0x7EAE8A, dark: 0x79AD8F) }
        var fern: Color { mix(light: 0x3F6955, dark: 0x8AB79A, foreground: true) }
        var buttonFill: Color { mix(light: 0x3F6955, dark: 0x8AB79A) }
        var ink: Color { mix(light: 0x29483B, dark: 0xE4F1EA, foreground: true) }
        var mutedInk: Color { mix(light: 0x526A5F, dark: 0xA9BFB5, foreground: true) }
        var skyDeep: Color { mix(light: 0x8EC8CE, dark: 0x78B1B8) }
        var sunlight: Color { mix(light: 0xF4D98E, dark: 0xE7C979) }
        var wall: Color { mix(light: 0xFBF8EF, dark: 0x102322) }
        var wallShade: Color { mix(light: 0xF4EFDF, dark: 0x0C1B1B) }
        var windowLight: Color { mix(light: 0xFFFDF4, dark: 0x507886) }
        var sprout: Color { mix(light: 0x89A95E, dark: 0xA4D7AC) }
        var stem: Color { mix(light: 0xD6DEC5, dark: 0x2A4D45) }
        var brandBackground: Color { mix(light: 0x355A47, dark: 0x203A34) }
        var brandLeaf: Color { mix(light: 0xACCFA4, dark: 0x8AB79A) }
        var surface: Color {
            mix(light: 0xFFFFFF, dark: 0x1B302D, lightAlpha: 0.56, darkAlpha: 0.88)
        }
        var surfaceStrong: Color {
            mix(light: 0xFFFFFF, dark: 0x233C37, lightAlpha: 0.78, darkAlpha: 0.96)
        }
        var border: Color {
            mix(light: 0xFFFFFF, dark: 0xA2C5B8, lightAlpha: 0.72, darkAlpha: 0.2)
        }
        var buttonText: Color { mix(light: 0xFFFFFF, dark: 0x10251E, foreground: true) }
        var progressTrack: Color {
            mix(light: 0xFFFFFF, dark: 0x87AA9E, lightAlpha: 0.48, darkAlpha: 0.2)
        }

        func background(for phase: SessionPhase) -> LinearGradient {
            let colors: [Color]
            switch phase {
            case .completed:
                colors = [
                    mix(light: 0xDFF3EE, dark: 0x163036),
                    mix(light: 0xC8E9EC, dark: 0x1B3934)
                ]
            case .resting:
                colors = [
                    mix(light: 0xEEF8EF, dark: 0x102723),
                    mix(light: 0xD8EEE3, dark: 0x18332C)
                ]
            case .focus, .ready:
                colors = [
                    mist,
                    mix(light: 0xE7F4E8, dark: 0x142A26)
                ]
            }
            return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    struct ActivityPalette {
        let scheme: ColorScheme
        private var low: UInt { scheme == .dark ? 0x315B4B : 0xCDE8D4 }
        private var peak: UInt { scheme == .dark ? 0xA4E3AE : 0x285D45 }
        var emptyColor: Color { Color(hex: scheme == .dark ? 0x263A36 : 0xE4EDE4) }
        var lowColor: Color { Color(hex: low) }
        var peakColor: Color { Color(hex: peak) }

        // Use the same sRGB ramp for the legend, the cell and its contrast calculation.
        func swatch(count: Int, maximum: Int) -> (fill: Color, ink: Color) {
            let dark = Color(hex: 0x031009)
            let light = Color(hex: 0xFBFFFB)
            guard count > 0 else { return (emptyColor, scheme == .dark ? light : dark) }
            let t = ActivityHistory.intensity(count: count, peak: maximum)
            func channel(_ shift: Int) -> Double {
                let a = Double((low >> shift) & 0xFF)
                let b = Double((peak >> shift) & 0xFF)
                return (a + (b - a) * t) / 255
            }
            func linear(_ c: Double) -> Double {
                c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            let r = channel(16), g = channel(8), b = channel(0)
            let luminance = 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
            return (Color(red: r, green: g, blue: b), luminance > 0.185 ? dark : light)
        }
    }

    static func background(for phase: SessionPhase) -> LinearGradient {
        adaptive.background(for: phase)
    }
}

private struct GardenPaletteKey: EnvironmentKey {
    static let defaultValue = GardenTheme.adaptive
}

extension EnvironmentValues {
    var gardenPalette: GardenTheme.Palette {
        get { self[GardenPaletteKey.self] }
        set { self[GardenPaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(nsColor: NSColor(hex: hex, alpha: alpha))
    }

    static func adaptive(
        light: UInt,
        dark: UInt,
        lightAlpha: Double = 1,
        darkAlpha: Double = 1
    ) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let match = appearance.bestMatch(from: [
                    .accessibilityHighContrastDarkAqua,
                    .darkAqua,
                    .accessibilityHighContrastAqua,
                    .aqua
                ])
                let usesDarkColors = match == .darkAqua
                    || match == .accessibilityHighContrastDarkAqua
                return NSColor(
                    hex: usesDarkColors ? dark : light,
                    alpha: usesDarkColors ? darkAlpha : lightAlpha
                )
            }
        )
    }
}

private extension NSColor {
    convenience init(hex: UInt, alpha: Double = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

@MainActor
enum GardenAppearance {
    static func resolved(for mode: AppearanceMode) -> NSAppearance? {
        let increasedContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        let name: NSAppearance.Name
        if mode == .night {
            name = increasedContrast ? .accessibilityHighContrastDarkAqua : .darkAqua
        } else {
            name = increasedContrast ? .accessibilityHighContrastAqua : .aqua
        }
        return NSAppearance(named: name)
    }
}

struct GardenCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(GardenTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(GardenTheme.border, lineWidth: 1)
                    )
                    .shadow(color: GardenTheme.shadow, radius: 24, y: 12)
            )
    }
}

extension View {
    func gardenCard() -> some View {
        modifier(GardenCardModifier())
    }
}
