import SwiftUI

/// A small, unoccupied version of the main window. Positions are in the
/// compact panel's 390 × 238 coordinate space.
struct ReminderWindow: View {
    let night: Bool
    @Environment(\.gardenPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.wall, palette.wallShade],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            projection
            landscape
                .frame(width: 127, height: 166)
                .clipShape(WindowArch())
                .position(x: 281, y: 113)

            GardenArt.oak
                .frame(width: 190, height: 202)
                .colorMultiply(night ? Color(hex: 0xE0D0C1) : .white)
                .shadow(color: Color(hex: 0x39230F, alpha: 0.24), radius: 3, x: -1, y: 3)
                .position(x: 282, y: 121)

            Ellipse()
                .fill(Color(hex: 0x4B270F, alpha: 0.46))
                .frame(width: 21, height: 3)
                .blur(radius: 1)
                .position(x: 224, y: 196)
            GardenArt.sprout
                .frame(width: 39, height: 58)
                .colorMultiply(night ? Color(hex: 0xCDD8CA) : .white)
                .position(x: 224, y: 179)
        }
        // A single drift when presented, with no timer while waiting for a choice.
        .onAppear { settled = true }
    }

    private var landscape: some View {
        ZStack {
            LinearGradient(
                colors: night ? [Color(hex: 0x103447), Color(hex: 0x64A2B4)]
                              : [Color(hex: 0x93DBEC), Color(hex: 0xF6FCED)],
                startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.62)
            )
            HStack(alignment: .bottom, spacing: 8) {
                GardenArt.cloud.frame(width: 72, height: 24)
                    .offset(y: -9)
                GardenArt.cloud.frame(width: 56, height: 19)
            }
            .opacity(night ? 0.06 : 0.9)
            .position(x: settled || reduceMotion ? 65 : 52, y: 53)
            .animation(reduceMotion ? nil : .easeOut(duration: 4), value: settled)
            .id(reduceMotion) // Stop an in-flight drift if Reduce Motion changes.

            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF196), Color(hex: 0xFFD264)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 23, height: 23)
                    .shadow(color: Color(hex: 0xFFE8A3), radius: 9)
                    .opacity(night ? 0 : 1)
                ZStack {
                    Image(systemName: "moon.fill").font(.system(size: 23))
                    Image(systemName: "sparkle").font(.system(size: 9)).offset(x: -34, y: 4)
                }
                .foregroundStyle(Color(hex: 0xFFF0A6))
                .shadow(color: palette.sunlight.opacity(0.65), radius: 7)
                .opacity(night ? 1 : 0)
            }
            .position(x: 86, y: 33)

            GardenArt.terraces
                .frame(width: 210, height: 140)
                .colorMultiply(night ? Color(hex: 0x377985) : .white)
                .overlay {
                    if night {
                        Ellipse()
                            .fill(palette.sunlight.opacity(0.64))
                            .frame(width: 17, height: 6)
                            .blur(radius: 3)
                            .position(x: 175, y: 63)
                        EveningLights(time: nil)
                    }
                }
                .position(x: 24, y: 114)
        }
    }

    private var projection: some View {
        let shade = Color(hex: night ? 0x041412 : 0x916833)
        return ZStack {
            Path { path in
                path.addLines([CGPoint(x: 61, y: 0), CGPoint(x: 0, y: 57),
                               CGPoint(x: 0, y: 80), CGPoint(x: 61, y: 24)])
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [.clear, night ? palette.windowLight.opacity(0.34) : shade.opacity(0.25)],
                                 startPoint: .leading, endPoint: .trailing))
            .frame(width: 61, height: 80)
            .blur(radius: 1.5)
            .position(x: 213.5, y: 77)

            Path { path in
                path.addLines([CGPoint(x: 50, y: 0), CGPoint(x: 202, y: 0),
                               CGPoint(x: 164, y: 44), CGPoint(x: 0, y: 44)])
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [shade.opacity(night ? 0.7 : 0.31), .clear],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: 202, height: 44)
            .blur(radius: 1.5)
            .position(x: 257, y: 222)
        }
    }
}
