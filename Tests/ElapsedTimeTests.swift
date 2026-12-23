import Foundation

@main
enum ElapsedTimeTests {
    static func main() {
        var failures = 0

        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                failures += 1
                fputs("FAIL: \(message)\n", stderr)
            }
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let start = calendar.date(from: DateComponents(year: 2026, month: 3, day: 31, hour: 0, minute: 0, second: 0))!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 10, minute: 50, second: 12))!

        let elapsed = ElapsedTime.between(start, now, calendar: calendar)
        expect(!elapsed.isFuture, "elapsed should not be in the future")
        expect(elapsed.years == 0, "years == 0, got \(elapsed.years)")
        expect(elapsed.months == 8, "months == 8, got \(elapsed.months)")
        expect(elapsed.hours == 10, "hours == 10, got \(elapsed.hours)")
        expect(elapsed.minutes == 50, "minutes == 50, got \(elapsed.minutes)")
        expect(elapsed.seconds == 12, "seconds == 12, got \(elapsed.seconds)")
        expect(elapsed.totalDays == 267, "totalDays == 267, got \(elapsed.totalDays)")

        let compact = DisplayFormat.monthsDaysTotal.render(elapsed, customTemplate: "", showSeconds: false)
        expect(compact == "8M 22D (267)" || compact == "8M 23D (267)", "monthsDaysTotal rendered \(compact)")

        let days = DisplayFormat.days.render(elapsed, customTemplate: "", showSeconds: false)
        expect(days == "267d", "days rendered \(days)")

        let custom = DisplayFormat.custom.render(
            elapsed,
            customTemplate: "{months}M {days}D ({total_days})",
            showSeconds: false
        )
        expect(custom.contains("(267)"), "custom rendered \(custom)")

        expect(DisplayFormat.validateCustom("") != nil, "empty custom should fail")
        expect(DisplayFormat.validateCustom("hello") != nil, "tokenless custom should fail")
        expect(DisplayFormat.validateCustom("{total_days}d") == nil, "valid custom should pass")

        let future = ElapsedTime.between(now, start, calendar: calendar)
        expect(future.isFuture, "future interval should be marked future")

        let progress = MilestoneProgress.make(start: start, now: now, calendar: calendar)
        expect(progress.achieved.contains(where: { $0.id == "6m" }), "6 months should be achieved")
        expect(progress.next?.id == "9m", "next milestone should be 9 months, got \(progress.next?.id ?? "nil")")
        expect(progress.fraction > 0 && progress.fraction < 1, "progress should be between 0 and 1")

        if failures == 0 {
            print("All tests passed")
            print("Sample elapsed: \(elapsed.months) months, \(elapsed.days) days, \(elapsed.totalDays) total days, \(elapsed.clock)")
        } else {
            fputs("\(failures) test(s) failed\n", stderr)
            exit(1)
        }
    }
}
