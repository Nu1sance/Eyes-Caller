import AppKit
import SwiftUI

struct HorizonGardenView: View {
    let phase: SessionPhase
    let daylight: DaylightTransition
    let restProgress: Double
    let windowIsVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pointer = CGSize.zero
    @State private var lastPointerUpdate: TimeInterval = 0

    private let size = CGSize(width: 438, height: 454)
    private var paused: Bool { reduceMotion || !windowIsVisible }

    var body: some View {
        // Keep the character, shadows and ambient motion on the low-power clock.
        TimelineView(.animation(minimumInterval: 1.0 / 15, paused: paused)) { _ in
            let now = ProcessInfo.processInfo.systemUptime
            let light = paused ? daylight.mode.nightFraction : daylight.value(at: now)
            scene(night: light, time: reduceMotion ? 0 : now)
        }
        .frame(width: size.width, height: size.height)
        .rotation3DEffect(.degrees(-pointer.height), axis: (x: 1, y: 0, z: 0), perspective: 0.3)
        .rotation3DEffect(.degrees(pointer.width * 1.3), axis: (x: 0, y: 1, z: 0), perspective: 0.3)
        .contentShape(Rectangle())
        .onContinuousHover { updatePointer(for: $0, in: size) }
        .onChange(of: paused) { paused in
            if paused {
                pointer = .zero
                lastPointerUpdate = 0
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(phase == .resting ? "坐在窗台上举起望远镜看远山的孩子" : "坐在拱窗旁的孩子和远处的梯田")
    }

    // The opening overlaps the inside edge of the painted frame. The sill, pot
    // and seated figure share one plane, so they stay in contact during hover.
    private func scene(night: Double, time: TimeInterval) -> some View {
        ZStack {
            WindowProjection(night: night)

            ZStack {
                WindowSky(time: time, pointer: pointer, phase: phase)
                terraces(night: night, time: time)
                    .offset(x: pointer.width * 5, y: pointer.height * 3)
                if phase == .resting && !reduceMotion {
                    // The line starts at the lenses and follows the distant ridge.
                    Path { path in
                        path.move(to: CGPoint(x: 190, y: 233))
                        path.addLine(to: CGPoint(x: 296 + pointer.width * 5, y: 198 + pointer.height * 3))
                    }
                    .trim(from: 0, to: max(0.12, restProgress))
                    .stroke(Color(hex: 0xF8FAD1, alpha: 0.75),
                            style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [1, 6]))
                    .animation(.linear(duration: 0.85), value: restProgress)
                }
            }
            .frame(width: 348, height: 368)
            .clipShape(WindowArch())
            .position(x: 217, y: 192)

            GardenArt.oak
                .frame(width: 524, height: 450)
                .blur(radius: 0.4)
                .colorMultiply(tint(night, red: 0.41, green: 0.52, blue: 0.66))
                .shadow(color: Color(hex: 0x39230F, alpha: 0.26), radius: 4, x: -2, y: 4)
                .position(x: 219, y: 212)

            contactShadow(width: 41, x: 49)
            GardenArt.sprout
                .frame(width: 74, height: 111)
                .colorMultiply(tint(night, red: 0.54, green: 0.7, blue: 0.83))
                .rotationEffect(.degrees(phase == .resting ? 0 : sin(time * 0.85) * 1.2),
                                anchor: UnitPoint(x: 0.5, y: 0.79))
                .position(x: 51, y: 345)

            contactShadow(width: 125, x: 154)
            WindowCompanion(phase: phase, pose: CompanionPose(phase: phase, time: time, moving: !paused))
                .frame(width: 184, height: 276)
                .id(phase)
                .transition(.opacity)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: phase)
                .colorMultiply(tint(night, red: 0.74, green: 0.83, blue: 0.95))
                .shadow(color: Color(hex: 0x392B21, alpha: 0.26), radius: 5, x: -4, y: 7)
                .position(x: 172, y: 314)
        }
        .frame(width: size.width, height: size.height)
    }

    private func contactShadow(width: CGFloat, x: CGFloat) -> some View {
        Ellipse()
            .fill(Color(hex: 0x4B270F, alpha: 0.52))
            .frame(width: width, height: 6)
            .blur(radius: 2.5)
            .position(x: x, y: 378)
    }

    private func terraces(night: Double, time: TimeInterval) -> some View {
        GardenArt.terraces
            .background {
                // A hazy ridge moves more slowly than the foreground fields.
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 70))
                    path.addCurve(to: CGPoint(x: 210, y: 39),
                                  control1: CGPoint(x: 103, y: 61),
                                  control2: CGPoint(x: 134, y: 22))
                    path.addCurve(to: CGPoint(x: 278, y: 30),
                                  control1: CGPoint(x: 237, y: 46),
                                  control2: CGPoint(x: 255, y: 32))
                    path.addCurve(to: CGPoint(x: 376, y: 48),
                                  control1: CGPoint(x: 305, y: 28),
                                  control2: CGPoint(x: 336, y: 51))
                    path.addLine(to: CGPoint(x: 376, y: 90))
                    path.addLine(to: CGPoint(x: 0, y: 90))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(hex: 0xC1E1E5), Color(hex: 0xECF4DF)],
                                     startPoint: .top, endPoint: .bottom))
                .offset(x: -pointer.width * 2, y: -pointer.height)
            }
            .colorMultiply(tint(night, red: 0.21, green: 0.43, blue: 0.57))
            .overlay {
                if night > 0.65 {
                    EveningLights(time: time)
                        .opacity((night - 0.65) / 0.35)
                }
            }
            .frame(width: 366, height: 244)
            .position(x: 174, y: 254)
    }

    private func tint(_ night: Double, red: Double, green: Double, blue: Double) -> Color {
        Color(red: 1 - (1 - red) * night, green: 1 - (1 - green) * night, blue: 1 - (1 - blue) * night)
    }

    private func updatePointer(for hoverPhase: HoverPhase, in size: CGSize) {
        guard !reduceMotion, size.width > 0, size.height > 0 else {
            pointer = .zero
            return
        }

        switch hoverPhase {
        case .active(let location):
            let now = ProcessInfo.processInfo.systemUptime
            guard now - lastPointerUpdate >= 1.0 / 30.0 else { return }
            lastPointerUpdate = now

            let normalizedX = min(max((location.x / size.width) * 2 - 1, -1), 1)
            let normalizedY = min(max((location.y / size.height) * 2 - 1, -1), 1)
            withAnimation(.interactiveSpring(response: 0.2, dampingFraction: 0.86)) {
                pointer = CGSize(width: normalizedX, height: normalizedY)
            }

        case .ended:
            lastPointerUpdate = 0
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                pointer = .zero
            }
        }
    }
}

// Draw the broad shadows *behind* the opening. Only the short contact
// shadow on the oak itself should reach the landscape inside the arch.
private struct WindowProjection: View {
    let night: Double

    var body: some View {
        let daylight = 1 - night
        let shade = Color(red: 0.36 * daylight, green: 0.25 * daylight + 0.035 * night,
                          blue: 0.11 * daylight + 0.045 * night)
        let light = GardenTheme.Palette(night: night).windowLight

        ZStack {
            // Light from the upper right projects the left curve onto the wall.
            WindowArch()
                .fill(shade.opacity(0.21 + night * 0.28))
                .frame(width: 369, height: 360)
                .blur(radius: 15)
                .position(x: 197 + night * 9, y: 203)

            Path { path in
                path.move(to: CGPoint(x: 103, y: 51))
                path.addQuadCurve(to: CGPoint(x: -10, y: 160), control: CGPoint(x: 18, y: 111))
                path.addLine(to: CGPoint(x: -10, y: 364))
                path.addLine(to: CGPoint(x: 100, y: 236))
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [light.opacity(0), light, light.opacity(0.24)],
                                 startPoint: .leading, endPoint: .trailing))
            .blur(radius: 3)
            .opacity(0.94 - 0.77 * night)

            // A soft leaf silhouette crosses the sunlit strip beside the arch.
            GardenArt.sprout
                .renderingMode(.template)
                .foregroundStyle(shade)
                .frame(width: 151, height: 226)
                .mask(alignment: .top) { Rectangle().frame(height: 112) }
                .rotationEffect(.degrees(32))
                .blur(radius: 3.5)
                .opacity(0.17 * daylight)
                .position(x: 9, y: 244)

            // The sill blocks a longer diagonal band. Leave a break between
            // the shadows for a shaft of warm light beside the dangling feet.
            Path { path in
                path.addLines([CGPoint(x: 5, y: 389), CGPoint(x: 430, y: 389),
                               CGPoint(x: 346, y: 500), CGPoint(x: -48, y: 500)])
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [shade.opacity(0.33 + 0.15 * night), .clear],
                                 startPoint: UnitPoint(x: 0.5, y: 0.86),
                                 endPoint: UnitPoint(x: 0.5, y: 1.07)))
            .blur(radius: 11)

            Path { path in
                path.addLines([CGPoint(x: 270, y: 417), CGPoint(x: 336, y: 417),
                               CGPoint(x: 255, y: 520), CGPoint(x: 186, y: 520)])
                path.closeSubpath()
            }
            .fill(light)
            .blur(radius: 3)
            .opacity(0.87 - 0.73 * night)

            RoundedRectangle(cornerRadius: 5)
                .fill(shade.opacity(0.25 + night * 0.16))
                .frame(width: 416, height: 14)
                .blur(radius: 6)
                .position(x: 211, y: 396)
        }
        .frame(width: 438, height: 454)
        .allowsHitTesting(false)
    }
}

private struct WindowArch: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addArc(center: CGPoint(x: rect.midX, y: rect.minY + rect.width / 2),
                        radius: rect.width / 2, startAngle: .degrees(180), endAngle: .degrees(360),
                        clockwise: false)
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

@MainActor
enum GardenArt {
    static let cloud = image("Cloud")
    static let oak = image("Oak")
    static let terraces = image("Terraces")
    static let sprout = image("Sprout")
    private static let focused = image("Focused")
    private static let ready = image("Ready")
    private static let lookout = image("Lookout")
    private static let relaxed = image("Relaxed")

    static func figure(_ phase: SessionPhase) -> Image {
        switch phase {
        case .focus: focused
        case .ready: ready
        case .resting: lookout
        case .completed: relaxed
        }
    }

    private static func image(_ name: String) -> Image {
        let bundle = Bundle.main.bundleURL.pathExtension == "app" ? Bundle.main : Bundle.module
        guard let url = bundle.url(forResource: name, withExtension: "png", subdirectory: "WindowGarden"),
              let image = NSImage(contentsOf: url) else {
            assertionFailure("Missing window artwork: \(name)")
            return Image(systemName: "photo")
        }
        return Image(nsImage: image).resizable().interpolation(.high)
    }
}

struct WindowOcclusionReader: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isVisible: $isVisible)
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            context.coordinator.attach(to: view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isVisible = $isVisible
        DispatchQueue.main.async {
            context.coordinator.attach(to: nsView.window)
        }
    }

    @MainActor
    final class Coordinator {
        var isVisible: Binding<Bool>
        private weak var window: NSWindow?
        private nonisolated(unsafe) var observation: NSObjectProtocol?

        init(isVisible: Binding<Bool>) {
            self.isVisible = isVisible
        }

        deinit {
            if let observation {
                NotificationCenter.default.removeObserver(observation)
            }
        }

        func attach(to window: NSWindow?) {
            guard self.window !== window else {
                updateVisibility()
                return
            }
            if let observation {
                NotificationCenter.default.removeObserver(observation)
            }
            self.window = window
            guard let window else { return }
            observation = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.updateVisibility()
                }
            }
            updateVisibility()
        }

        private func updateVisibility() {
            guard let window else { return }
            let visible = window.isVisible
                && !window.isMiniaturized
                && window.occlusionState.contains(.visible)
            if isVisible.wrappedValue != visible {
                isVisible.wrappedValue = visible
            }
        }
    }
}
