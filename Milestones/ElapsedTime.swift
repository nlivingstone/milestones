import Foundation

struct ElapsedTime: Equatable, Sendable {
    var years: Int
    var months: Int
    var days: Int
    var hours: Int
    var minutes: Int
    var seconds: Int
    var totalDays: Int
    var yearDays: Int
    var isFuture: Bool

    var totalHours: Int { totalDays * 24 + hours }

    static func between(_ start: Date, _ end: Date, calendar: Calendar = .current) -> ElapsedTime {
        if end < start {
            let remaining = between(end, start, calendar: calendar)
            return ElapsedTime(
                years: remaining.years,
                months: remaining.months,
                days: remaining.days,
                hours: remaining.hours,
                minutes: remaining.minutes,
                seconds: remaining.seconds,
                totalDays: remaining.totalDays,
                yearDays: remaining.yearDays,
                isFuture: true
            )
        }

        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: start,
            to: end
        )

        let years = max(components.year ?? 0, 0)
        let months = max(components.month ?? 0, 0)
        let days = max(components.day ?? 0, 0)
        let hours = max(components.hour ?? 0, 0)
        let minutes = max(components.minute ?? 0, 0)
        let seconds = max(components.second ?? 0, 0)
        let totalDays = max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 0)

        let yearDays: Int
        if years > 0, let anniversary = calendar.date(byAdding: .year, value: years, to: start) {
            yearDays = max(calendar.dateComponents([.day], from: anniversary, to: end).day ?? 0, 0)
        } else {
            yearDays = totalDays
        }

        return ElapsedTime(
            years: years,
            months: months,
            days: days,
            hours: hours,
            minutes: minutes,
            seconds: seconds,
            totalDays: totalDays,
            yearDays: yearDays,
            isFuture: false
        )
    }

    var clock: String {
        String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    var shortClock: String {
        String(format: "%d:%02d:%02d", hours, minutes, seconds)
    }
}
