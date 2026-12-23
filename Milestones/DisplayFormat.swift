import Foundation

enum DisplayFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    case compact
    case compactClock
    case monthsDaysTotal
    case days
    case daysTime
    case long
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .compact: "Compact"
        case .compactClock: "Compact with time"
        case .monthsDaysTotal: "Months, days, total"
        case .days: "Days only"
        case .daysTime: "Days with time"
        case .long: "Long"
        case .custom: "Custom"
        }
    }

    var subtitle: String {
        switch self {
        case .compact: "8mo 22d"
        case .compactClock: "8mo 22d  14:30:45"
        case .monthsDaysTotal: "8M 22D (267)"
        case .days: "267d"
        case .daysTime: "267d 14:30:45"
        case .long: "8 months, 22 days"
        case .custom: "Your own template"
        }
    }

    var usesClock: Bool {
        switch self {
        case .compactClock, .daysTime: true
        case .custom: true
        default: false
        }
    }

    static let customTokens = [
        "{years}", "{months}", "{days}", "{year_days}", "{total_days}",
        "{hours}", "{minutes}", "{seconds}",
        "{hours02}", "{minutes02}", "{seconds02}"
    ]

    static func validateCustom(_ template: String) -> String? {
        let trimmed = template.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Enter a custom template."
        }
        if !customTokens.contains(where: { trimmed.contains($0) }) {
            return "Include at least one token, such as {total_days} or {hours02}."
        }
        return nil
    }

    func render(_ elapsed: ElapsedTime, customTemplate: String, showSeconds: Bool) -> String {
        if elapsed.isFuture {
            return "Starts soon"
        }

        switch self {
        case .compact:
            return compact(elapsed, includeClock: showSeconds, showSeconds: showSeconds)
        case .compactClock:
            return compact(elapsed, includeClock: true, showSeconds: showSeconds)
        case .monthsDaysTotal:
            let base = monthsDaysTotal(elapsed)
            return showSeconds ? "\(base)  \(clock(elapsed, showSeconds: true))" : base
        case .days:
            return showSeconds ? "\(elapsed.totalDays)d  \(clock(elapsed, showSeconds: true))" : "\(elapsed.totalDays)d"
        case .daysTime:
            return "\(elapsed.totalDays)d \(clock(elapsed, showSeconds: showSeconds))"
        case .long:
            return long(elapsed, includeSeconds: showSeconds)
        case .custom:
            let template = customTemplate.trimmingCharacters(in: .whitespacesAndNewlines)
            if template.isEmpty {
                return compact(elapsed, includeClock: true, showSeconds: showSeconds)
            }
            return applyCustom(template, elapsed: elapsed)
        }
    }

    func menuBarTitle(
        elapsed: ElapsedTime,
        label: String,
        customTemplate: String,
        showSeconds: Bool
    ) -> String {
        let value = render(elapsed, customTemplate: customTemplate, showSeconds: showSeconds)
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return value
        }
        return "\(trimmed)  \(value)"
    }

    private func compact(_ elapsed: ElapsedTime, includeClock: Bool, showSeconds: Bool) -> String {
        var parts: [String] = []
        if elapsed.years > 0 {
            parts.append("\(elapsed.years)y")
        }
        if elapsed.months > 0 {
            parts.append("\(elapsed.months)mo")
        }
        if elapsed.days > 0 || parts.isEmpty && elapsed.totalDays > 0 {
            parts.append("\(elapsed.days > 0 ? elapsed.days : elapsed.totalDays)d")
        }

        if includeClock || parts.isEmpty {
            parts.append(clock(elapsed, showSeconds: showSeconds))
        }

        return parts.joined(separator: " ")
    }

    private func monthsDaysTotal(_ elapsed: ElapsedTime) -> String {
        if elapsed.years > 0 {
            return "\(elapsed.years)Y \(elapsed.months)M \(elapsed.days)D (\(elapsed.totalDays))"
        }
        if elapsed.months > 0 {
            return "\(elapsed.months)M \(elapsed.days)D (\(elapsed.totalDays))"
        }
        return "\(elapsed.totalDays)D"
    }

    private func long(_ elapsed: ElapsedTime, includeSeconds: Bool) -> String {
        var segments: [String] = []
        if elapsed.years > 0 { segments.append(plural(elapsed.years, "year")) }
        if elapsed.months > 0 { segments.append(plural(elapsed.months, "month")) }
        if elapsed.days > 0 { segments.append(plural(elapsed.days, "day")) }
        if elapsed.hours > 0 || segments.isEmpty { segments.append(plural(elapsed.hours, "hour")) }
        if elapsed.minutes > 0 || segments.isEmpty { segments.append(plural(elapsed.minutes, "minute")) }
        if includeSeconds {
            segments.append(plural(elapsed.seconds, "second"))
        }
        return segments.joined(separator: ", ")
    }

    private func clock(_ elapsed: ElapsedTime, showSeconds: Bool) -> String {
        if showSeconds {
            return elapsed.clock
        }
        return String(format: "%02d:%02d", elapsed.hours, elapsed.minutes)
    }

    private func applyCustom(_ template: String, elapsed: ElapsedTime) -> String {
        template
            .replacingOccurrences(of: "{years}", with: "\(elapsed.years)")
            .replacingOccurrences(of: "{months}", with: "\(elapsed.months)")
            .replacingOccurrences(of: "{days}", with: "\(elapsed.days)")
            .replacingOccurrences(of: "{year_days}", with: "\(elapsed.yearDays)")
            .replacingOccurrences(of: "{total_days}", with: "\(elapsed.totalDays)")
            .replacingOccurrences(of: "{hours}", with: "\(elapsed.hours)")
            .replacingOccurrences(of: "{minutes}", with: "\(elapsed.minutes)")
            .replacingOccurrences(of: "{seconds}", with: "\(elapsed.seconds)")
            .replacingOccurrences(of: "{hours02}", with: String(format: "%02d", elapsed.hours))
            .replacingOccurrences(of: "{minutes02}", with: String(format: "%02d", elapsed.minutes))
            .replacingOccurrences(of: "{seconds02}", with: String(format: "%02d", elapsed.seconds))
    }

    private func plural(_ value: Int, _ unit: String) -> String {
        value == 1 ? "1 \(unit)" : "\(value) \(unit)s"
    }
}
