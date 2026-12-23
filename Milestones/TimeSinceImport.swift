import Foundation

struct TimeSinceImport: Equatable, Sendable {
    var since: Date
    var title: String
    var displayFormat: DisplayFormat
    var customFormat: String

    static func loadFromDefaultLocation() -> TimeSinceImport? {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/timesince/config.json")
        return load(from: url)
    }

    static func load(from url: URL) -> TimeSinceImport? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        guard let sinceString = json["since"] as? String, let since = parseDate(sinceString) else { return nil }

        let label = (json["label"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let custom = (json["custom_format"] as? String) ?? Preferences.default.customFormat
        let format = mapFormat(json["display_format"] as? String, custom: custom)

        return TimeSinceImport(
            since: since,
            title: label.isEmpty ? "Smoke-free" : label,
            displayFormat: format,
            customFormat: custom.isEmpty ? Preferences.default.customFormat : custom
        )
    }

    private static func mapFormat(_ raw: String?, custom: String) -> DisplayFormat {
        switch raw {
        case "days": return .days
        case "days_time": return .daysTime
        case "long": return .long
        case "custom":
            if custom.contains("{months}") && custom.contains("{total_days}") {
                return .monthsDaysTotal
            }
            return .custom
        default:
            return .compactClock
        }
    }

    private static func parseDate(_ value: String) -> Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }

        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: value) { return date }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        for format in ["yyyy-MM-dd'T'HH:mm:ssXXXXX", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }
}
