import AppKit
import Combine
import SwiftUI

struct EyesCallerRootView: View {
    @ObservedObject var model: RestSessionModel
    @ObservedObject var statistics: EyeCareStatisticsStore
    @ObservedObject var appearance: AppearanceController
    @Binding var showMenuBarIcon: Bool
    @State private var activeSheet: RootSheet?
    @State private var windowIsVisible = true
    @AppStorage("playGentleSound") private var playGentleSound = true
    @AppStorage("reminderStyle") private var reminderStyle = ReminderStyle.notificationAndPopup.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            RoomBackground(phase: model.phase)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                HomeHeader(phase: model.phase, appearance: appearance, activeSheet: $activeSheet)

                HStack(spacing: 10) {
                    SessionContentView(model: model)
                        .frame(width: 284, height: 414)

                    HorizonGardenView(phase: model.phase, daylight: appearance.daylight,
                                      restProgress: model.restProgress, windowIsVisible: windowIsVisible)
                }
                .padding(.leading, 40)
                .padding(.trailing, 28)
                .padding(.bottom, 28)
            }
        }
        .frame(width: 800, height: 590)
        .modifier(RoomLighting(daylight: appearance.daylight, windowIsVisible: windowIsVisible))
        .background(WindowOcclusionReader(isVisible: $windowIsVisible))
        .environment(\.colorScheme, appearance.mode.colorScheme)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.8),
            value: model.phase
        )
        .onReceive(model.reminderRequests) {
            presentReminder()
        }
        .onChange(of: model.phase) { phase in
            if phase != .ready {
                NotificationManager.shared.clearReminder()
                ReminderPanelController.shared.dismiss()
            }

            if phase == .completed, playGentleSound {
                NSSound(named: NSSound.Name("Tink"))?.play()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .eyesCallerStartRest)) { _ in
            ReminderPanelController.shared.dismiss()
            model.startRest()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .statistics:
                StatisticsView(statistics: statistics, appearance: appearance)
            case .settings:
                SettingsView(appearance: appearance, showMenuBarIcon: $showMenuBarIcon)
            }
        }
        .background(WindowAccessor(daylight: appearance.daylight))
    }

    private func presentReminder() {
        let selectedStyle = ReminderStyle(rawValue: reminderStyle) ?? .notificationAndPopup

        if selectedStyle == .notificationAndPopup {
            presentReminderPanel()
        }

        NotificationManager.shared.sendRestReminder { [model] delivered in
            guard model.phase == .ready else { return }
            if !delivered, selectedStyle == .notificationOnly {
                presentReminderPanel()
            }
        }
    }

    private func presentReminderPanel() {
        ReminderPanelController.shared.present(
            appearance: appearance,
            onStart: {
                model.startRest()
                ApplicationVisibility.showMainWindow()
            },
            onSnooze: {
                model.snooze()
            },
            onOpenMainWindow: {
                ApplicationVisibility.showMainWindow()
            }
        )
    }
}

// The sky and the room share one display-paced timeline during twilight.
// The controller publishes only the transition, never individual frames.
private struct RoomLighting: ViewModifier {
    let daylight: DaylightTransition
    let windowIsVisible: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animating = false

    func body(content: Content) -> some View {
        let paused = reduceMotion || !windowIsVisible
        TimelineView(.animation(paused: paused || !animating)) { _ in
            let night = paused ? daylight.mode.nightFraction
                : daylight.value(at: ProcessInfo.processInfo.systemUptime)
            content.environment(\.gardenPalette, GardenTheme.Palette(night: night))
        }
        .task(id: daylight) {
            let remaining = daylight.end - ProcessInfo.processInfo.systemUptime
            guard remaining > 0, !reduceMotion else {
                animating = false
                return
            }
            animating = true
            try? await Task.sleep(for: .seconds(remaining))
            guard !Task.isCancelled else { return }
            animating = false
        }
    }
}

private struct HomeHeader: View {
    let phase: SessionPhase
    @ObservedObject var appearance: AppearanceController
    @Binding var activeSheet: RootSheet?
    @Environment(\.gardenPalette) private var palette

    var body: some View {
        HStack(spacing: 11) {
            BrandMark(size: 42)

            VStack(alignment: .leading, spacing: 1) {
                Text("眺眺")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.ink)
                Text("Eyes Caller")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.mutedInk)
                    .tracking(1.2)
            }

            Spacer()

            StatusPill(phase: phase)

            Button {
                appearance.toggleManual()
            } label: {
                DayNightSymbol(day: "sun.max", night: "moon")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            .buttonStyle(IconButtonStyle())
            .accessibilityLabel(appearance.mode == .day ? "切换到夜晚模式" : "切换到白天模式")
            .help(appearance.mode == .day ? "切换到夜晚模式" : "切换到白天模式")

            Button {
                activeSheet = .statistics
            } label: {
                Image(systemName: "circle.grid.3x3.fill")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
            }
            .buttonStyle(IconButtonStyle())
            .accessibilityLabel("查看远眺足迹")
            .help("远眺足迹")

            Button {
                activeSheet = .settings
            } label: {
                ReminderSliders()
                    .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 18, height: 16)
            }
            .buttonStyle(IconButtonStyle())
            .accessibilityLabel("打开提醒设置")
            .help("提醒设置")
        }
        .padding(.horizontal, 38)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
}

private struct ReminderSliders: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = rect.width / 7
        for (x, y) in [(rect.midX - radius, rect.height * 0.24),
                       (rect.midX + radius, rect.height * 0.76)] {
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: x - radius, y: y))
            path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
            path.move(to: CGPoint(x: x + radius, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}

private struct RoomBackground: View {
    let phase: SessionPhase
    @Environment(\.gardenPalette) private var palette

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.wall, palette.wallShade],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            palette.background(for: phase)
                .opacity(phase == .completed ? 1 : phase == .resting ? 0.65 : 0)
        }
    }
}

private enum RootSheet: String, Identifiable {
    case statistics
    case settings

    var id: String { rawValue }
}

private struct WindowAccessor: NSViewRepresentable {
    let daylight: DaylightTransition

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        NSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.requestedDaylight = daylight
        DispatchQueue.main.async { [weak nsView] in
            guard coordinator.requestedDaylight == daylight else { return }
            configure(nsView?.window, coordinator: coordinator)
        }
    }

    private func configure(_ window: NSWindow?, coordinator: Coordinator) {
        guard let window else { return }
        window.identifier = ApplicationVisibility.mainWindowIdentifier
        window.title = "眺眺"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = .clear
        coordinator.window = window
        coordinator.applyAppearance(daylight, to: window)
        if let closeButton = window.standardWindowButton(.closeButton) {
            closeButton.target = coordinator
            closeButton.action = #selector(Coordinator.hideMainWindow)
        }
    }

    @MainActor
    final class Coordinator: NSObject {
        weak var window: NSWindow?
        var requestedDaylight: DaylightTransition?
        private var appliedDaylight: DaylightTransition?
        private weak var transitionOverlay: NSImageView?
        private nonisolated(unsafe) var appearanceObserver: NSObjectProtocol?
        private nonisolated(unsafe) var displayOptionsObserver: NSObjectProtocol?

        override init() {
            super.init()
            appearanceObserver = NotificationCenter.default.addObserver(
                forName: .eyesCallerAppearanceWillChange,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.captureBeforeAppearanceChange()
                }
            }
            displayOptionsObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, let window = self.window, let current = self.appliedDaylight else { return }
                    if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                        self.transitionOverlay?.removeFromSuperview()
                    }
                    self.applyAppearance(current, to: window)
                }
            }
        }

        deinit {
            if let appearanceObserver {
                NotificationCenter.default.removeObserver(appearanceObserver)
            }
            if let displayOptionsObserver {
                NSWorkspace.shared.notificationCenter.removeObserver(displayOptionsObserver)
            }
        }

        func applyAppearance(_ daylight: DaylightTransition, to window: NSWindow) {
            let resolvedAppearance = GardenAppearance.resolved(for: daylight.mode)
            let transitionChanged = appliedDaylight != daylight
            let appearanceVariantChanged = window.appearance?.name != resolvedAppearance?.name
            // An unrelated timer update may arrive while a fade is in progress.
            guard transitionChanged || appearanceVariantChanged else { return }
            appliedDaylight = daylight
            if appearanceVariantChanged { window.appearance = resolvedAppearance }
            if NSApp.appearance?.name != resolvedAppearance?.name { NSApp.appearance = resolvedAppearance }

            guard transitionChanged, let overlay = transitionOverlay else { return }

            // Keep the old frame fully opaque until SwiftUI has committed the
            // first frame of the new theme underneath it. Starting the fade on
            // the next main-loop turn prevents a one-frame color flash.
            DispatchQueue.main.async { [weak self, weak overlay] in
                guard let self, let overlay, self.transitionOverlay === overlay,
                      self.appliedDaylight == daylight else { return }
                guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
                    overlay.removeFromSuperview()
                    return
                }
                NSAnimationContext.runAnimationGroup { context in
                    // Protect the NSAppearance swap, then reveal the live color
                    // transition before the sun or moon moves appreciably.
                    context.duration = 0.12
                    context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                    overlay.animator().alphaValue = 0
                } completionHandler: {
                    Task { @MainActor in
                        overlay.removeFromSuperview()
                    }
                }
            }
        }

        private func captureBeforeAppearanceChange() {
            // Keep the visible fraction of an interrupted fade in the capture,
            // so a rapid reversal doesn't briefly expose the old target.
            let previousOverlay = transitionOverlay
            defer { previousOverlay?.removeFromSuperview() }
            guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                  let window,
                  window.isVisible,
                  window.occlusionState.contains(.visible),
                  let contentView = window.contentView else { return }
            if let previousOverlay, let opacity = previousOverlay.layer?.presentation()?.opacity {
                previousOverlay.alphaValue = CGFloat(opacity)
            }
            guard let previousImage = snapshot(of: contentView) else { return }

            // Install the old frame before AppearanceController publishes the
            // new mode, so there is never an uncovered frame during the swap.
            let overlay = PassThroughImageView(frame: contentView.bounds)
            overlay.wantsLayer = true
            overlay.image = previousImage
            overlay.imageScaling = .scaleAxesIndependently
            overlay.autoresizingMask = [.width, .height]
            contentView.addSubview(overlay, positioned: .above, relativeTo: nil)
            transitionOverlay = overlay

            // A coalesced day→night→day update may never call applyAppearance
            // with a different final mode. Always remove an unconsumed snapshot.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self, weak overlay] in
                guard let self, let overlay, self.transitionOverlay === overlay else { return }
                overlay.removeFromSuperview()
            }
        }

        @objc func hideMainWindow() {
            guard let window else { return }
            ApplicationVisibility.hideInMenuBar(window)
        }

        private func snapshot(of view: NSView?) -> NSImage? {
            guard let view, !view.bounds.isEmpty,
                  let representation = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
                return nil
            }
            view.cacheDisplay(in: view.bounds, to: representation)
            let image = NSImage(size: view.bounds.size)
            image.addRepresentation(representation)
            return image
        }
    }
}

private final class PassThroughImageView: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
