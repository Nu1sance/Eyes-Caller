import SwiftUI

/// Sky behind the ridgeline. All distances are points inside the 348 × 368 opening.
struct WindowSky: View {
    @Environment(\.gardenPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    let time: TimeInterval
    let pointer: CGSize
    let phase: SessionPhase

    // Read the live transition here, below the garden's 15 fps timeline.
    // This keeps the sun and moon in sync with the room without redrawing
    // the character at the display's refresh rate.
    private var night: Double { palette.night ?? (colorScheme == .dark ? 1 : 0) }

    var body: some View {
        ZStack {
            sky
            if night > 0.44 {
                stars
                    .opacity(ramp(0.44, 0.82))
                    .offset(x: pointer.width, y: pointer.height)
            }
            celestialBodies
                .offset(x: pointer.width * 2, y: pointer.height * 1.5)

            cloud(width: 163, y: 97, period: 48, phase: 0.32)
            cloud(width: 113, y: 130, period: 39, phase: 0.71)
            if night < 0.55 && phase != .resting {
                birds
                    .opacity(1 - ramp(0.15, 0.55))
                    .offset(x: pointer.width * 3, y: pointer.height * 2)
                    .transition(.opacity)
            }
        }
    }

    private func ramp(_ lower: Double, _ upper: Double) -> Double {
        let t = min(1, max(0, (night - lower) / (upper - lower)))
        return t * t * (3 - 2 * t)
    }

    private var sky: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xA5DBE9), Color(hex: 0xFFF7E1)],
                           startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.54))
            LinearGradient(colors: [Color(hex: 0x6489AC), Color(hex: 0xF4AD80), Color(hex: 0xFFDEA0)],
                           startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.54))
                .opacity(ramp(0.04, 0.43))
            LinearGradient(colors: [Color(hex: 0x102239), Color(hex: 0x27536A), Color(hex: 0x70A49D)],
                           startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6))
                .opacity(ramp(0.32, 0.94))
        }
    }

    @ViewBuilder private var celestialBodies: some View {
        let sunset = ramp(0.04, 0.53)
        let moonrise = ramp(0.45, 0.99)
        if sunset < 1 {
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xFFF5C4), Color(hex: 0xFFD072)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 45, height: 45)
                .shadow(color: Color(hex: 0xFFE598), radius: 10)
                .background(halo(0xFFF3B4))
                .scaleEffect(phase == .completed ? 1.18 : 1)
                .position(x: 127 - 51 * sunset,
                          y: 63 + 125 * sunset - 16 * sin(.pi * sunset))
        }
        if moonrise > 0 {
            Image(systemName: "moon.fill")
                .font(.system(size: 43))
                .foregroundStyle(Color(hex: 0xFFF2C7))
                .shadow(color: Color(hex: 0xFFEDBF, alpha: 0.65), radius: 10)
                .background(halo(0x98CEFA))
                .scaleEffect(phase == .completed ? 1.14 : 1)
                .position(x: 265 - 46 * moonrise,
                          y: 222 - 157 * moonrise - 22 * sin(.pi * moonrise))
        }
    }

    private func halo(_ hex: UInt) -> some View {
        Circle()
            .fill(RadialGradient(colors: [Color(hex: hex, alpha: 0.5), .clear],
                                 center: .center, startRadius: 8, endRadius: 76))
            .frame(width: 152, height: 152)
    }

    private func cloud(width: CGFloat, y: CGFloat, period: Double, phase: Double) -> some View {
        // Both edges lie outside the arch at the wrap, even at full parallax.
        let t = (time / period + phase).truncatingRemainder(dividingBy: 1)
        let x = (348 + width + 16) * t - width / 2 - 8
        return GardenArt.cloud
            .frame(width: width, height: width / 3)
            .opacity((0.94 - 0.78 * night) * (width > 120 ? 1 : 0.78))
            .position(x: x + pointer.width * 3, y: y + pointer.height * 2)
    }

    private var stars: some View {
        Canvas { context, _ in
            for index in 0..<36 {
                let x = Double((index * 79 + 7) % 340)
                let y = Double((index * 47 + 17) % 170)
                let r = index.isMultiple(of: 5) ? 1.4 : 0.9
                context.opacity = 0.66 + 0.28 * sin(time * 1.3 + x)
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                             with: .color(Color(hex: 0xFFF7DB)))
            }
        }
    }

    private var birds: some View {
        Canvas { context, _ in
            for index in 0..<3 {
                let i = Double(index)
                let x = 235 + 19 * i + 10 * sin(time * 0.26)
                let y = 151 - 9 * i + 3 * sin(time * 0.7 + i)
                let wing = 3.3 + i * 0.45
                let rise = 1.3 + 1.1 * sin(time * 3 + 2 * i)
                var path = Path()
                path.move(to: CGPoint(x: x - wing, y: y - rise))
                path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - 1.1, y: y - 1.9))
                path.addQuadCurve(to: CGPoint(x: x + wing, y: y - rise), control: CGPoint(x: x + 1.1, y: y - 1.9))
                context.stroke(path, with: .color(Color(hex: 0x476253)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }
        }
    }
}

struct EveningLights: View {
    // Leave the farmhouse lit without the fireflies in the compact reminder.
    let time: TimeInterval?

    var body: some View {
        Canvas { context, size in
            // Anchors measured in the source illustration of the farmhouse.
            for (x, y) in [(1229, 466), (1247, 466), (1278, 459), (1305, 459), (1327, 460)] {
                let center = CGPoint(x: size.width * CGFloat(x) / 1536, y: size.height * CGFloat(y) / 1024)
                let scale = size.width / 366
                let window = CGRect(x: center.x - 0.8 * scale, y: center.y - 1.2 * scale,
                                    width: 1.6 * scale, height: 2.4 * scale)
                context.fill(Path(window), with: .color(Color(hex: 0xFFDF87)))
            }
            guard let time else { return }
            for index in 0..<12 {
                let x = Double((index * 87 + 16) % 352) + 4 * sin(time + Double(index))
                let y = 118 + Double((index * 43) % 111) + 6 * cos(0.65 * time + Double(index))
                let point = CGPoint(x: x, y: y)
                let colors = Gradient(colors: [Color(hex: 0xFFF397), .clear])
                context.opacity = 0.64 + 0.32 * cos(time * 1.4 + x)
                context.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)),
                             with: .radialGradient(colors, center: point, startRadius: 0.9, endRadius: 5))
            }
        }
    }
}
