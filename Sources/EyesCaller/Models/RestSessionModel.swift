import Combine
import Foundation

enum SessionPhase: Equatable {
    case focus
    case ready
    case resting
    case completed
}

@MainActor
final class RestSessionModel: ObservableObject {
    static let focusDuration: TimeInterval = 20 * 60
    static let restDuration: TimeInterval = 20

    @Published private(set) var phase: SessionPhase = .focus
    @Published private(set) var nextReminderAt: Date
    @Published private(set) var restSecondsRemaining = Int(restDuration)
    @Published private(set) var focusSecondsRemaining = Int(focusDuration)
    @Published private(set) var isReminderPreview = false

    // A morning reminder is another presentation of the same pending rest.
    private let reminderRequested = PassthroughSubject<Void, Never>()
    var reminderRequests: AnyPublisher<Void, Never> { reminderRequested.eraseToAnyPublisher() }

    private var restEndsAt: Date?
    private var focusInterval = RestSessionModel.focusDuration
    private var tickerTask: Task<Void, Never>?
    private let statisticsStore: EyeCareStatisticsStore?
    private let calendar: Calendar
    private let dayStartMinutes: () -> Int
    private var nextMorning: (date: Date, minutes: Int, zone: String)?
    private var lastMorningReminder: Date?

    init(
        now: Date = .now,
        statisticsStore: EyeCareStatisticsStore? = nil,
        calendar: Calendar = .autoupdatingCurrent,
        dayStartMinutes: @escaping () -> Int = { 8 * 60 }
    ) {
        self.statisticsStore = statisticsStore
        self.calendar = calendar
        self.dayStartMinutes = dayStartMinutes
        nextReminderAt = now.addingTimeInterval(Self.focusDuration)
        tickerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self?.tick()
            }
        }
    }

    deinit {
        tickerTask?.cancel()
    }

    var restProgress: Double {
        1 - (Double(restSecondsRemaining) / Self.restDuration)
    }

    var focusProgress: Double {
        min(1, max(0, 1 - Double(focusSecondsRemaining) / focusInterval))
    }

    var formattedFocusTime: String {
        let minutes = focusSecondsRemaining / 60
        let seconds = focusSecondsRemaining % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func tick(now: Date = .now) {
        switch phase {
        case .focus, .completed:
            updateFocusCountdown(now: now)
            if focusSecondsRemaining == 0 {
                requestRest(at: now)
            }

        case .ready:
            if !isReminderPreview {
                checkMorningReminder(at: now)
            }

        case .resting:
            guard let restEndsAt else { return }
            let remaining = max(0, Int(ceil(restEndsAt.timeIntervalSince(now))))
            if restSecondsRemaining != remaining {
                restSecondsRemaining = remaining
            }
            if remaining == 0 {
                completeRest(at: restEndsAt)
            }
        }
    }

    func startRest(now: Date = .now) {
        if phase == .resting, let restEndsAt, now >= restEndsAt {
            completeRest(at: restEndsAt)
        }

        restSecondsRemaining = Int(Self.restDuration)
        restEndsAt = now.addingTimeInterval(Self.restDuration)
        isReminderPreview = false
        phase = .resting
    }

    func snooze(now: Date = .now) {
        focusInterval = 5 * 60
        nextReminderAt = now.addingTimeInterval(focusInterval)
        isReminderPreview = false
        phase = .focus
        updateFocusCountdown(now: now)
    }

    func returnToFocus(now: Date = .now) {
        isReminderPreview = false
        updateFocusCountdown(now: now)
        if focusSecondsRemaining == 0 {
            requestRest(at: now)
        } else {
            phase = .focus
        }
    }

    func showReminderPreview() {
        isReminderPreview = true
        phase = .ready
        reminderRequested.send()
    }

    func closeReminderPreview(now: Date = .now) {
        guard isReminderPreview else { return }
        returnToFocus(now: now)
    }

    private func requestRest(at now: Date) {
        // Start at actual delivery time. A countdown that expired during sleep
        // already produces its normal reminder on wake.
        scheduleMorning(after: now)
        phase = .ready
        reminderRequested.send()
    }

    private func scheduleMorning(after now: Date) {
        let minutes = dayStartMinutes()
        let time = DateComponents(hour: minutes / 60, minute: minutes % 60, second: 0)
        let date = calendar.nextDate(after: now, matching: time, matchingPolicy: .nextTime,
                                     repeatedTimePolicy: .first)
        nextMorning = date.map { ($0, minutes, calendar.timeZone.identifier) }
    }

    private func checkMorningReminder(at now: Date) {
        guard let nextMorning, nextMorning.minutes == dayStartMinutes(),
              nextMorning.zone == calendar.timeZone.identifier else {
            // Changing the schedule should never cause an immediate notification.
            scheduleMorning(after: now)
            return
        }
        guard now >= nextMorning.date else { return }

        // Advance from now so a weekend asleep only produces one reminder.
        scheduleMorning(after: now)
        if let lastMorningReminder, calendar.isDate(lastMorningReminder, inSameDayAs: now) { return }
        lastMorningReminder = now
        reminderRequested.send()
    }

    private func completeRest(at now: Date) {
        restSecondsRemaining = 0
        restEndsAt = nil
        focusInterval = Self.focusDuration
        nextReminderAt = now.addingTimeInterval(focusInterval)
        focusSecondsRemaining = Int(Self.focusDuration)
        statisticsStore?.recordCompletion(at: now)
        phase = .completed
    }

    private func updateFocusCountdown(now: Date) {
        let remaining = max(0, Int(ceil(nextReminderAt.timeIntervalSince(now))))
        if focusSecondsRemaining != remaining {
            focusSecondsRemaining = remaining
        }
    }
}
