import SwiftUI

struct CompactReminderView: View {
    static let panelSize = CGSize(width: 390, height: 238)

    @ObservedObject var appearance: AppearanceController
    let onStart: () -> Void
    let onSnooze: () -> Void
    let onOpenMainWindow: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let palette = GardenTheme.Palette(night: appearance.mode.nightFraction)
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        ZStack(alignment: .leading) {
            ReminderWindow(night: appearance.mode == .night)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                Text("眺眺")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.fern)
                    .padding(.bottom, 8)
                Text(RestReminderCopy.title)
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.ink)
                Text(RestReminderCopy.message)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.mutedInk)
                    .padding(.top, 8)

                HStack(spacing: 8) {
                    Button(RestReminderCopy.start, action: onStart)
                        .buttonStyle(PrimaryGardenButtonStyle(height: 40, horizontalPadding: 15))
                        .keyboardShortcut(.defaultAction)
                    Button("5 分钟后", action: onSnooze)
                        .buttonStyle(SoftGardenButtonStyle(height: 40, horizontalPadding: 12))
                }
                .padding(.top, 26)
            }
            .fixedSize()
            .padding(.leading, 20)
        }
        .frame(width: Self.panelSize.width, height: Self.panelSize.height)
        .overlay(alignment: .topTrailing) {
            Button(action: onOpenMainWindow) {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.ink)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("打开主界面")
            .accessibilityLabel("打开眺眺主界面")
            .padding(6)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(palette.border, lineWidth: 1).allowsHitTesting(false))
        .environment(\.gardenPalette, palette)
        .preferredColorScheme(appearance.mode.colorScheme)
        .background {
            PanelAppearanceAccessor(mode: appearance.mode)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.8), value: appearance.mode)
    }
}

private struct PanelAppearanceAccessor: NSViewRepresentable {
    let mode: AppearanceMode

    func makeCoordinator() -> Coordinator {
        Coordinator(mode: mode)
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            context.coordinator.attach(to: view.window, mode: mode)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            context.coordinator.attach(to: nsView.window, mode: mode)
        }
    }

    @MainActor
    final class Coordinator {
        private weak var window: NSWindow?
        private var mode: AppearanceMode
        private nonisolated(unsafe) var displayOptionsObserver: NSObjectProtocol?

        init(mode: AppearanceMode) {
            self.mode = mode
            displayOptionsObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.applyAppearance()
                }
            }
        }

        deinit {
            if let displayOptionsObserver {
                NSWorkspace.shared.notificationCenter.removeObserver(displayOptionsObserver)
            }
        }

        func attach(to window: NSWindow?, mode: AppearanceMode) {
            self.window = window
            self.mode = mode
            applyAppearance()
        }

        private func applyAppearance() {
            window?.appearance = GardenAppearance.resolved(for: mode)
        }
    }
}
