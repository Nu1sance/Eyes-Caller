// Run from the repository root on macOS without XCTest.
// swiftc -swift-version 6 Sources/EyesCaller/Models/*.swift Scripts/check-morning-reminder.swift -o /tmp/eyes-morning && /tmp/eyes-morning
import Combine
import Foundation

@main
struct MorningReminderChecks {
    @MainActor static func main() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        }

        let suite = "eyes-morning-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = date(25, 22, 10)
        let appearance = AppearanceController(defaults: defaults, calendar: calendar, now: { start }, startsTicker: false)
        let stats = EyeCareStatisticsStore(defaults: defaults, calendar: calendar, now: { start })
        let model = RestSessionModel(now: start, statisticsStore: stats, calendar: calendar,
                                     dayStartMinutes: { appearance.dayStartMinutes })
        var count = 0
        let subscription = model.reminderRequests.sink { count += 1 }
        defer { subscription.cancel() }

        model.tick(now: date(25, 22, 30))
        appearance.toggleManual(at: date(25, 23))
        appearance.toggleManual(at: date(26, 7))
        model.tick(now: date(26, 7, 59))
        precondition(count == 1 && !appearance.automaticEnabled)
        model.tick(now: date(26, 8))
        model.tick(now: date(26, 8, 1))
        precondition(count == 2 && model.phase == .ready && stats.totalCount == 0)

        // Editing the start time after today's reminder must not send another.
        appearance.setDayStart(minutes: 9 * 60 + 15)
        model.tick(now: date(26, 8, 10))
        model.tick(now: date(26, 9, 15))
        model.tick(now: date(27, 9, 14))
        precondition(count == 2)
        model.tick(now: date(27, 9, 15))
        precondition(count == 3)
        model.tick(now: date(29, 11))
        model.tick(now: date(29, 12))
        precondition(count == 4)

        // Snooze expires in sleep. Only the regular reminder is due on wake.
        model.snooze(now: date(29, 12))
        model.tick(now: date(30, 10))
        model.tick(now: date(30, 10, 1))
        precondition(count == 5 && model.phase == .ready && stats.totalCount == 0)
        model.snooze(now: date(31, 9, 13))
        model.showReminderPreview()
        model.tick(now: date(31, 9, 15))
        precondition(count == 6 && model.isReminderPreview)
        model.closeReminderPreview(now: date(31, 9, 15))
        precondition(model.phase == .focus && model.formattedFocusTime == "03:00")
        print("Morning reminder checks passed")
    }
}
