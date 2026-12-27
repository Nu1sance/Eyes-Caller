import SwiftUI

struct SessionContentView: View {
    @ObservedObject var model: RestSessionModel

    var body: some View {
        Group {
            switch model.phase {
            case .focus:
                FocusSessionView(model: model)
            case .ready:
                RestReadyView(model: model)
            case .resting:
                RestingView(model: model)
            case .completed:
                RestCompletedView(model: model)
            }
        }
        .id(model.phase)
        .transition(
            .asymmetric(
                insertion: .opacity.combined(with: .move(edge: .bottom)),
                removal: .opacity
            )
        )
    }
}

private struct FocusSessionView: View {
    @Environment(\.gardenPalette) private var palette
    @ObservedObject var model: RestSessionModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()
            Text("下次远眺还有")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(palette.ink)
                .padding(.leading, 4)

            Text(model.formattedFocusTime)
                .font(.system(size: 100, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(palette.ink)
                .padding(.top, 2)
                .contentTransition(.numericText())
                .accessibilityLabel("距离下次远眺还有 \(model.formattedFocusTime)")

            progressVine
                .padding(.horizontal, 5)

            HStack(spacing: 22) {
                Button {
                    model.startRest()
                } label: {
                    Label("现在远眺", systemImage: "eye")
                        .frame(minWidth: 132, minHeight: 54)
                }
                .buttonStyle(PrimaryGardenButtonStyle(height: 54))

                Button {
                    model.showReminderPreview()
                } label: {
                    Text("预览提醒")
                }
                .buttonStyle(.plain)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.fern)
                .help("预览 20 分钟后出现的提醒界面")
            }
            .padding(.top, 40)

            Spacer()

            Text("看向约 6 米外，放松 20 秒")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var progressVine: some View {
        let progress = model.focusProgress
        return GeometryReader { geometry in
            let x = 9 + (geometry.size.width - 18) * progress
            ZStack(alignment: .bottomLeading) {
                Capsule().fill(palette.stem).frame(height: 7)
                Capsule().fill(palette.sprout).frame(width: x, height: 7)
                Path { path in
                    path.move(to: CGPoint(x: x, y: 21))
                    path.addQuadCurve(to: CGPoint(x: x + 1, y: 9), control: CGPoint(x: x - 2, y: 14))
                }
                .stroke(palette.sprout, lineWidth: 1.6)
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Ellipse().fill(palette.sprout)
                        .frame(width: 12, height: 6)
                        .rotationEffect(.degrees(-side * 32))
                        .position(x: x + side * 5, y: 8 - side * 2)
                }
            }
            .animation(reduceMotion ? nil : .linear(duration: 0.9), value: progress)
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }
}

private struct RestReadyView: View {
    @Environment(\.gardenPalette) private var palette
    @ObservedObject var model: RestSessionModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Circle()
                    .fill(palette.sunlight.opacity(0.24))
                    .frame(width: 60, height: 60)
                    .scaleEffect(breathe ? 1.13 : 0.94)
                DayNightSymbol(day: "sun.horizon.fill", night: "moon.stars.fill")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(palette.fern)
            }
            .padding(.bottom, 22)

            Text(RestReminderCopy.title)
                .font(.system(size: 38, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink)

            Text(RestReminderCopy.message)
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)

            Button {
                model.startRest()
            } label: {
                HStack(spacing: 9) {
                    Text(RestReminderCopy.start)
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(PrimaryGardenButtonStyle())
            .keyboardShortcut(.defaultAction)
            .padding(.top, 30)

            if model.isReminderPreview {
                Button("返回工作计时") {
                    model.closeReminderPreview()
                }
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .padding(.top, 18)
            } else {
                Button("5 分钟后再提醒") {
                    model.snooze()
                }
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .padding(.top, 18)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .onAppear {
            updateBreathing(for: reduceMotion)
        }
        .onChange(of: reduceMotion) { shouldReduceMotion in
            updateBreathing(for: shouldReduceMotion)
        }
    }

    private func updateBreathing(for shouldReduceMotion: Bool) {
        if shouldReduceMotion {
            withAnimation(.linear(duration: 0)) {
                breathe = false
            }
        } else {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }
}

private struct RestingView: View {
    @Environment(\.gardenPalette) private var palette
    @ObservedObject var model: RestSessionModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CircularProgressRing(
                progress: model.restProgress,
                seconds: model.restSecondsRemaining
            )

            Text("把目光放远一点")
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink)
                .padding(.top, 24)

            Text("不用盯着倒计时。望向窗外、远处的树，或房间最远的角落。")
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "speaker.wave.1.fill")
                Text("完成后会用颜色告诉你")
            }
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(palette.mutedInk)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct RestCompletedView: View {
    @Environment(\.gardenPalette) private var palette
    @ObservedObject var model: RestSessionModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Circle()
                    .fill(palette.surfaceStrong)
                    .frame(width: 76, height: 76)
                    .scaleEffect(appeared ? 1 : 0.72)

                Image(systemName: "checkmark")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.fern)
                    .scaleEffect(appeared ? 1 : 0.5)
            }
            .overlay(alignment: .bottomTrailing) {
                DayNightSymbol(day: "sun.max.fill", night: "moon.stars.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(palette.ink)
                    .frame(width: 29, height: 29)
                    .background(palette.sunlight.opacity(0.28), in: Circle())
            }

            Text("远眺完成")
                .font(.system(size: 40, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink)
                .padding(.top, 24)

            Text("眼睛休息了 20 秒，下一轮专注已经开始。")
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundStyle(palette.mutedInk)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)

            Button("回到工作") {
                model.returnToFocus()
            }
            .buttonStyle(SoftGardenButtonStyle())
            .padding(.top, 28)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.62)) {
                appeared = true
            }
        }
    }
}
