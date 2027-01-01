import Foundation

/// A "player day". It rolls over at 4 AM, so a 1 AM session still counts for the evening before.
public struct DayKey: Hashable, Comparable, Codable, Sendable {
    public static let rolloverHour = 4

    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        let key = DayKey(year: parts.year!, month: parts.month!, day: parts.day!)
        self = parts.hour! < Self.rolloverHour ? key.adding(-1, calendar: calendar) : key
    }

    /// Noon on this day, which is safe from daylight saving changes.
    public func date(calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    public func adding(_ days: Int, calendar: Calendar) -> DayKey {
        let moved = calendar.date(byAdding: .day, value: days, to: date(calendar: calendar))!
        let parts = calendar.dateComponents([.year, .month, .day], from: moved)
        return DayKey(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    public func days(until other: DayKey, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: date(calendar: calendar), to: other.date(calendar: calendar)).day!
    }

    public func weekday(calendar: Calendar) -> Int {
        calendar.component(.weekday, from: date(calendar: calendar))
    }

    public static func < (a: DayKey, b: DayKey) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}
