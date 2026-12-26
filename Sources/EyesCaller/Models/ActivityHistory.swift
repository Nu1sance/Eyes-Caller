import Foundation

/// Columns always begin on a local Monday. A partial first/last week has holes, not zeroes.
struct ActivityHistory {
    let calendar: Calendar
    let firstDay: Date
    let today: Date
    let firstMonday: Date
    let weekCount: Int

    init(firstUsedAt: Date, today: Date, timeZone: TimeZone = .autoupdatingCurrent) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.calendar = calendar
        self.today = calendar.startOfDay(for: today)
        firstDay = min(calendar.startOfDay(for: firstUsedAt), self.today)
        let offset = (calendar.component(.weekday, from: firstDay) + 5) % 7
        firstMonday = calendar.date(byAdding: .day, value: -offset, to: firstDay) ?? firstDay
        weekCount = (calendar.dateComponents([.day], from: firstMonday, to: self.today).day ?? 0) / 7 + 1
    }

    func week(containing date: Date) -> Int {
        let days = calendar.dateComponents([.day], from: firstMonday, to: date).day ?? 0
        return min(weekCount - 1, max(0, days / 7))
    }

    func day(week: Int, row: Int) -> Date? {
        guard let date = calendar.date(byAdding: .day, value: week * 7 + row, to: firstMonday),
              date >= firstDay, date <= today else { return nil }
        return date
    }

    func range(from start: Int, through end: Int) -> ClosedRange<Date> {
        let lower = day(week: start, row: 0) ?? firstDay
        let upper = day(week: end, row: 6) ?? today
        return lower...upper
    }

    func label(for date: Date, year: Bool = true) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let prefix = year ? "\(parts.year!)年" : ""
        return "\(prefix)\(parts.month!)月\(parts.day!)日"
    }

    func monthStarts(in range: ClosedRange<Date>) -> [Date] {
        var result = [range.lowerBound]
        while let last = result.last, let next = calendar.dateInterval(of: .month, for: last)?.end,
              next > last, next <= range.upperBound {
            result.append(next)
        }
        return result
    }

    static func intensity(count: Int, peak: Int) -> Double {
        guard count > 0, peak > 0 else { return 0 }
        return peak == 1 ? 1 : min(1, Double(count - 1) / Double(peak - 1))
    }
}
