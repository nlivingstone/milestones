import Foundation

struct Milestone: Identifiable, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case hours(Int)
        case days(Int)
        case months(Int)
        case years(Int)
    }

    let id: String
    let title: String
    let kind: Kind

    func date(from start: Date, calendar: Calendar = .current) -> Date? {
        switch kind {
        case .hours(let hours):
            return calendar.date(byAdding: .hour, value: hours, to: start)
        case .days(let days):
            return calendar.date(byAdding: .day, value: days, to: start)
        case .months(let months):
            return calendar.date(byAdding: .month, value: months, to: start)
        case .years(let years):
            return calendar.date(byAdding: .year, value: years, to: start)
        }
    }

    static let catalog: [Milestone] = [
        Milestone(id: "1h", title: "1 hour", kind: .hours(1)),
        Milestone(id: "12h", title: "12 hours", kind: .hours(12)),
        Milestone(id: "1d", title: "1 day", kind: .days(1)),
        Milestone(id: "3d", title: "3 days", kind: .days(3)),
        Milestone(id: "1w", title: "1 week", kind: .days(7)),
        Milestone(id: "2w", title: "2 weeks", kind: .days(14)),
        Milestone(id: "1m", title: "1 month", kind: .months(1)),
        Milestone(id: "100d", title: "100 days", kind: .days(100)),
        Milestone(id: "3m", title: "3 months", kind: .months(3)),
        Milestone(id: "6m", title: "6 months", kind: .months(6)),
        Milestone(id: "9m", title: "9 months", kind: .months(9)),
        Milestone(id: "1y", title: "1 year", kind: .years(1)),
        Milestone(id: "18m", title: "18 months", kind: .months(18)),
        Milestone(id: "2y", title: "2 years", kind: .years(2)),
        Milestone(id: "3y", title: "3 years", kind: .years(3)),
        Milestone(id: "5y", title: "5 years", kind: .years(5)),
        Milestone(id: "10y", title: "10 years", kind: .years(10))
    ]
}

struct MilestoneProgress: Equatable, Sendable {
    var achieved: [Milestone]
    var next: Milestone?
    var nextDate: Date?
    var previousDate: Date
    var fraction: Double

    static func make(start: Date, now: Date, calendar: Calendar = .current) -> MilestoneProgress {
        var achieved: [Milestone] = []
        var next: Milestone?
        var nextDate: Date?
        var previousDate = start

        for milestone in Milestone.catalog {
            guard let date = milestone.date(from: start, calendar: calendar) else { continue }
            if date <= now {
                achieved.append(milestone)
                previousDate = date
            } else {
                next = milestone
                nextDate = date
                break
            }
        }

        let fraction: Double
        if let nextDate {
            let span = nextDate.timeIntervalSince(previousDate)
            fraction = span > 0 ? min(max(now.timeIntervalSince(previousDate) / span, 0), 1) : 0
        } else {
            fraction = 1
        }

        return MilestoneProgress(
            achieved: achieved,
            next: next,
            nextDate: nextDate,
            previousDate: previousDate,
            fraction: fraction
        )
    }
}

enum RelativeTime {
    static func until(_ date: Date, from now: Date, calendar: Calendar = .current) -> String {
        if date <= now { return "now" }

        let elapsed = ElapsedTime.between(now, date, calendar: calendar)
        if elapsed.totalDays >= 2 {
            return "in \(elapsed.totalDays) days"
        }
        if elapsed.totalDays == 1 {
            return "in 1 day"
        }
        if elapsed.hours >= 1 {
            return elapsed.hours == 1 ? "in 1 hour" : "in \(elapsed.hours) hours"
        }
        if elapsed.minutes >= 1 {
            return elapsed.minutes == 1 ? "in 1 minute" : "in \(elapsed.minutes) minutes"
        }
        return "in a moment"
    }
}
