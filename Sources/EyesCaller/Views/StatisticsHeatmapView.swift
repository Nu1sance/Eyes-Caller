import AppKit
import SwiftUI

struct StatisticsHeatmapView: View {
    @ObservedObject var statistics: EyeCareStatisticsStore
    let referenceDate: Date

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .caption2) private var cell: CGFloat = 26
    @ScaledMetric(relativeTo: .caption2) private var gap: CGFloat = 6
    @ScaledMetric(relativeTo: .caption2) private var labelWidth: CGFloat = 21
    @ScaledMetric(relativeTo: .caption2) private var monthHeight: CGFloat = 18
    @State private var scrollX: CGFloat = 0
    @State private var hovered: Date?
    @State private var selected: Date?
    @State private var cursor: Date?
    @State private var keyboard = HistoryKeyboardView.Responder()

    private var pitch: CGFloat { cell + gap }
    private var palette: GardenTheme.ActivityPalette { .init(scheme: colorScheme) }
    private var gridHeight: CGFloat { 7 * pitch - gap }
    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        let history = ActivityHistory(firstUsedAt: statistics.firstUsedAt, today: referenceDate)
        let peak = statistics.peakDailyCount
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 8) {
                GeometryReader { bounds in
                    let available = bounds.size.width - labelWidth - 10
                    let columns = max(1, Int((available + gap) / pitch))
                    let width = CGFloat(columns) * pitch - gap
                    let lastStart = max(0, history.weekCount - columns)
                    let offset = min(max(0, scrollX), CGFloat(lastStart) * pitch)
                    let first = min(lastStart, Int((offset / pitch).rounded()))
                    let end = min(history.weekCount - 1, first + columns - 1)
                    let dates = history.range(from: first, through: end)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            dateMenu(history, dates: dates, proxy: proxy)
                            Spacer(minLength: 4)
                            navigation(history, first: first, lastStart: lastStart, proxy: proxy)
                        }
                        .frame(height: 28)

                        HStack(alignment: .top, spacing: 10) {
                            VStack(spacing: gap) {
                                ForEach(weekdays, id: \.self) { day in
                                    Text(day).frame(width: labelWidth, height: cell)
                                }
                            }
                            .padding(.top, monthHeight + gap)
                            .accessibilityHidden(true)

                            VStack(spacing: gap) {
                                months(history, dates: dates, width: width, offset: offset)
                                calendarGrid(history, peak: peak, width: width, proxy: proxy)
                                    .onChange(of: history.weekCount) { count in
                                        if first + columns >= count - 1 {
                                            scroll(proxy, to: count - 1, anchor: .trailing)
                                        }
                                    }
                                    .onChange(of: columns) { _ in
                                        scroll(proxy, to: end, anchor: .trailing)
                                    }
                            }
                            .frame(width: width)
                        }
                        .font(.system(.caption2, design: .rounded, weight: .semibold))
                        .foregroundStyle(GardenTheme.mutedInk)
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 38 + monthHeight + gap + gridHeight + 14)

                ViewThatFits(in: .horizontal) {
                    HStack {
                        readout(history).fixedSize()
                        Spacer(minLength: 12)
                        ActivityLegend(peak: peak, palette: palette).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        readout(history)
                        ActivityLegend(peak: peak, palette: palette)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .font(.system(.caption, design: .rounded, weight: .medium))
                .foregroundStyle(GardenTheme.mutedInk)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .gardenCard()
    }

    private func dateMenu(_ history: ActivityHistory, dates: ClosedRange<Date>, proxy: ScrollViewProxy) -> some View {
        let sameYear = history.calendar.isDate(dates.lowerBound, equalTo: dates.upperBound, toGranularity: .year)
        let start = history.label(for: dates.lowerBound)
        let end = history.label(for: dates.upperBound, year: !sameYear)
        return Menu {
            let months = history.monthStarts(in: history.firstDay...history.today)
            let years = Dictionary(grouping: months) { history.calendar.component(.year, from: $0) }
            ForEach(years.keys.sorted(by: >), id: \.self) { year in
                Menu("\(String(year))年") {
                    ForEach(years[year] ?? [], id: \.self) { month in
                        Button("\(history.calendar.component(.month, from: month))月") {
                            selected = month
                            cursor = nil
                            scroll(proxy, to: history.week(containing: month), anchor: .leading)
                        }
                    }
                }
            }
        } label: {
            Text(dates.lowerBound == dates.upperBound ? start : "\(start) – \(end)")
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(GardenTheme.ink)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .menuStyle(.borderlessButton)
        .fixedSize(horizontal: true, vertical: false)
        .help("跳转到指定月份")
    }

    private func navigation(_ history: ActivityHistory, first: Int, lastStart: Int, proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 8) {
            Button {
                scroll(proxy, to: max(0, first - 4), anchor: .leading)
            } label: {
                Image(systemName: "chevron.left").frame(width: 26, height: 26)
            }
            .disabled(first == 0)
            .accessibilityLabel("往前四周")
            Button("今天") {
                selected = nil
                hovered = nil
                cursor = nil
                scroll(proxy, to: history.weekCount - 1, anchor: .trailing)
            }
            Button {
                scroll(proxy, to: min(lastStart, first + 4), anchor: .leading)
            } label: {
                Image(systemName: "chevron.right").frame(width: 26, height: 26)
            }
            .disabled(first == lastStart)
            .accessibilityLabel("往后四周")
        }
        .font(.system(.caption, design: .rounded, weight: .semibold))
        .buttonStyle(.plain)
        .foregroundStyle(GardenTheme.fern)
    }

    private func scroll(_ proxy: ScrollViewProxy, to week: Int, anchor: UnitPoint?) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.24)) {
            proxy.scrollTo(week, anchor: anchor)
        }
    }

    private func months(
        _ history: ActivityHistory, dates: ClosedRange<Date>, width: CGFloat, offset: CGFloat
    ) -> some View {
        let starts = history.monthStarts(in: dates)
        let leading = max(0, width + gap - CGFloat(history.weekCount) * pitch)
        let labelSpan = pitch
        let nextX = starts.dropFirst().first.map {
            leading + CGFloat(history.week(containing: $0)) * pitch - offset
        } ?? width
        return ZStack(alignment: .leading) {
            Color.clear
            ForEach(starts, id: \.self) { date in
                let x = leading + CGFloat(history.week(containing: date)) * pitch - offset
                // On a partial first week, reserve the column for the new month.
                if starts.count == 1 || date != dates.lowerBound || nextX - max(0, x) >= labelSpan - 1 {
                    Text("\(history.calendar.component(.month, from: date))月")
                        .fixedSize()
                        .frame(width: labelSpan)
                        .offset(x: min(width - labelSpan, max(0, x - gap / 2)))
                }
            }
        }
        .frame(width: width, height: monthHeight)
        .accessibilityHidden(true)
    }

    private func calendarGrid(
        _ history: ActivityHistory, peak: Int, width: CGFloat, proxy: ScrollViewProxy
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: true) {
            // Fixed pitches keep LazyHStack's estimated width exact even when
            // hundreds of weeks are outside the visible region.
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(0..<history.weekCount, id: \.self) { week in
                    VStack(spacing: gap) {
                        ForEach(0..<7, id: \.self) { row in
                            if let date = history.day(week: week, row: row) {
                                dayCell(date, history: history, peak: peak)
                            } else {
                                Color.clear.frame(width: cell, height: cell).accessibilityHidden(true)
                            }
                        }
                    }
                    .frame(width: pitch, alignment: .leading)
                    .id(week)
                }
            }
            .padding(.trailing, -gap)
            .frame(minWidth: width, alignment: .trailing)
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(
                        key: HistoryOffset.self,
                        value: -geometry.frame(in: .named("historyViewport")).minX
                    )
                }
            }
            .padding(.bottom, 14)
        }
        .frame(width: width, height: gridHeight + 14)
        .coordinateSpace(name: "historyViewport")
        .onPreferenceChange(HistoryOffset.self) { scrollX = $0 }
        .onAppear { proxy.scrollTo(history.weekCount - 1, anchor: .trailing) }
        .background {
            HistoryKeyboardView(responder: keyboard) { command in
                switch command {
                case .move(let delta):
                    let from = cursor ?? selected ?? hovered ?? history.today
                    guard let date = history.calendar.date(byAdding: .day, value: delta, to: from),
                          (history.firstDay...history.today).contains(date) else { return }
                    selected = nil
                    hovered = nil
                    cursor = date
                    scroll(proxy, to: history.week(containing: date), anchor: nil)
                case .pin:
                    let date = selected ?? hovered ?? cursor ?? history.today
                    selected = selected == date ? nil : date
                case .clear:
                    selected = nil
                    cursor = nil
                }
            }
        }
    }

    private func dayCell(_ date: Date, history: ActivityHistory, peak: Int) -> some View {
        let count = statistics.count(on: date)
        let today = date == history.today
        let highlighted = (selected ?? hovered ?? cursor) == date
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        let label = "\(history.label(for: date))，完成 \(count) 次远眺"
        let swatch = palette.swatch(count: count, maximum: peak)
        return shape
            .fill(swatch.fill)
            .overlay {
                if highlighted {
                    Text("\(count)")
                        .font(.system(size: cell * 0.45, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(swatch.ink)
                        .padding(3)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                shape.strokeBorder(today || highlighted ? swatch.ink : GardenTheme.subtleBorder,
                                   lineWidth: today ? 2 : 1)
            }
            .frame(width: cell, height: cell)
            .onHover { inside in
                if inside { hovered = date }
                else if hovered == date { hovered = nil }
            }
            .onTapGesture {
                keyboard.window?.makeFirstResponder(keyboard)
                cursor = nil
                selected = selected == date ? nil : date
            }
            .help(label)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(selected == date ? .isSelected : [])
    }

    private func readout(_ history: ActivityHistory) -> some View {
        let date = selected ?? hovered ?? cursor ?? history.today
        let weekday = weekdays[(history.calendar.component(.weekday, from: date) + 5) % 7]
        return HStack(spacing: 6) {
            if selected != nil {
                Button {
                    selected = nil
                    cursor = nil
                } label: {
                    Image(systemName: "pin.slash")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("取消固定")
            }
            Text("\(history.label(for: date)) 周\(weekday) · \(statistics.count(on: date)) 次")
                .monospacedDigit()
        }
    }
}

// Keep the native focus ring off the entire scroll view on macOS 13 and later.
// Only the active day draws an outline. Key events stay local to this responder.
private struct HistoryKeyboardView: NSViewRepresentable {
    enum Command { case move(Int), pin, clear }

    let responder: Responder
    let handle: (Command) -> Void

    func makeNSView(context: Context) -> Responder {
        responder.focusRingType = .none
        return responder
    }

    func updateNSView(_ view: Responder, context: Context) {
        view.handle = handle
    }

    static func dismantleNSView(_ view: Responder, coordinator: ()) {
        view.handle = nil
    }

    final class Responder: NSView {
        var handle: ((Command) -> Void)?
        override var acceptsFirstResponder: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func keyDown(with event: NSEvent) {
            guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else {
                super.keyDown(with: event)
                return
            }
            if event.charactersIgnoringModifiers == "\u{1b}" {
                cancelOperation(nil)
                return
            }
            switch event.specialKey {
            case .tab: window?.selectNextKeyView(nil)
            case .backTab: window?.selectPreviousKeyView(nil)
            case .leftArrow: handle?(.move(-7))
            case .rightArrow: handle?(.move(7))
            case .upArrow: handle?(.move(-1))
            case .downArrow: handle?(.move(1))
            case .carriageReturn, .enter: handle?(.pin)
            default: super.keyDown(with: event)
            }
        }

        override func cancelOperation(_ sender: Any?) {
            handle?(.clear)
            window?.makeFirstResponder(nil)
        }
    }
}

private struct HistoryOffset: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct ActivityLegend: View {
    let peak: Int
    let palette: GardenTheme.ActivityPalette

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3)
                .fill(palette.emptyColor)
                .frame(width: 12, height: 12)
            Text("0 次")
            if peak > 0 {
                if peak > 1 {
                    Text("1 次").padding(.leading, 8)
                    Capsule()
                        .fill(LinearGradient(colors: [palette.lowColor, palette.peakColor],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: 92, height: 9)
                } else {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(palette.peakColor)
                        .frame(width: 12, height: 12)
                }
                Text("\(peak) 次")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("颜色按全部历史计算，单日最高 \(peak) 次")
    }
}
