import Foundation

enum MenuBarDisplayMode: String, CaseIterable, Identifiable, Sendable {
    case appIcon
    case milestone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appIcon: "App icon"
        case .milestone: "Milestone"
        }
    }
}

struct Preferences: Equatable, Sendable {
    var milestones: [TrackedMilestone]
    var selectedID: UUID?
    var displayFormat: DisplayFormat
    var customFormat: String
    var showSeconds: Bool
    var showIconInMenuBar: Bool
    var menuBarDisplayMode: MenuBarDisplayMode
    var menuBarMilestoneID: UUID?
    var launchAtLogin: Bool
    var notifyOnMilestone: Bool
    var hasCompletedSetup: Bool

    static let `default` = Preferences(
        milestones: [],
        selectedID: nil,
        displayFormat: .monthsDaysTotal,
        customFormat: "{months}M {days}D ({total_days})",
        showSeconds: false,
        showIconInMenuBar: true,
        menuBarDisplayMode: .appIcon,
        menuBarMilestoneID: nil,
        launchAtLogin: false,
        notifyOnMilestone: true,
        hasCompletedSetup: false
    )

    var selectedMilestone: TrackedMilestone? {
        if let selectedID, let match = milestones.first(where: { $0.id == selectedID }) {
            return match
        }
        return milestones.first
    }
}

enum PreferencesStore {
    private static let defaults = UserDefaults.standard

    private enum Key {
        static let milestones = "milestones"
        static let selectedID = "selectedMilestoneID"
        static let since = "since"
        static let title = "title"
        static let displayFormat = "displayFormat"
        static let customFormat = "customFormat"
        static let showSeconds = "showSeconds"
        static let showIconInMenuBar = "showIconInMenuBar"
        static let menuBarDisplayMode = "menuBarDisplayMode"
        static let menuBarMilestoneID = "menuBarMilestoneID"
        static let launchAtLogin = "launchAtLogin"
        static let notifyOnMilestone = "notifyOnMilestone"
        static let hasCompletedSetup = "hasCompletedSetup"
    }

    static func load() -> Preferences {
        var prefs = Preferences.default

        if let data = defaults.data(forKey: Key.milestones),
           let decoded = try? JSONDecoder().decode([TrackedMilestone].self, from: data) {
            prefs.milestones = decoded.map { milestone in
                var copy = milestone
                copy.icon = MilestoneIcon.sanitized(copy.icon)
                return copy
            }
        }

        if let rawID = defaults.string(forKey: Key.selectedID) {
            prefs.selectedID = UUID(uuidString: rawID)
        }

        if let raw = defaults.string(forKey: Key.displayFormat),
           let format = DisplayFormat(rawValue: raw) {
            prefs.displayFormat = format
        }
        if let custom = defaults.string(forKey: Key.customFormat) {
            prefs.customFormat = custom
        }
        if defaults.object(forKey: Key.showSeconds) != nil {
            prefs.showSeconds = defaults.bool(forKey: Key.showSeconds)
        }
        if defaults.object(forKey: Key.showIconInMenuBar) != nil {
            prefs.showIconInMenuBar = defaults.bool(forKey: Key.showIconInMenuBar)
        }
        if let raw = defaults.string(forKey: Key.menuBarDisplayMode),
           let mode = MenuBarDisplayMode(rawValue: raw) {
            prefs.menuBarDisplayMode = mode
        }
        if let rawID = defaults.string(forKey: Key.menuBarMilestoneID) {
            prefs.menuBarMilestoneID = UUID(uuidString: rawID)
        }
        if defaults.object(forKey: Key.launchAtLogin) != nil {
            prefs.launchAtLogin = defaults.bool(forKey: Key.launchAtLogin)
        }
        if defaults.object(forKey: Key.notifyOnMilestone) != nil {
            prefs.notifyOnMilestone = defaults.bool(forKey: Key.notifyOnMilestone)
        }
        prefs.hasCompletedSetup = defaults.bool(forKey: Key.hasCompletedSetup)

        if prefs.milestones.isEmpty, defaults.object(forKey: Key.since) != nil {
            let since = Date(timeIntervalSince1970: defaults.double(forKey: Key.since))
            let resolvedTitle = defaults.string(forKey: Key.title) ?? "Smoke-free"
            let milestone = TrackedMilestone(
                title: resolvedTitle,
                since: since,
                icon: MilestoneIcon.suggested(for: resolvedTitle)
            )
            prefs.milestones = [milestone]
            prefs.selectedID = milestone.id
            prefs.hasCompletedSetup = true
            save(prefs)
        }

        if prefs.selectedMilestone == nil {
            prefs.selectedID = prefs.milestones.first?.id
        }
        if let menuBarMilestoneID = prefs.menuBarMilestoneID,
           !prefs.milestones.contains(where: { $0.id == menuBarMilestoneID }) {
            prefs.menuBarMilestoneID = prefs.selectedID
        }

        return prefs
    }

    static func save(_ prefs: Preferences) {
        if let data = try? JSONEncoder().encode(prefs.milestones) {
            defaults.set(data, forKey: Key.milestones)
        }
        if let selectedID = prefs.selectedID {
            defaults.set(selectedID.uuidString, forKey: Key.selectedID)
        } else {
            defaults.removeObject(forKey: Key.selectedID)
        }
        defaults.set(prefs.displayFormat.rawValue, forKey: Key.displayFormat)
        defaults.set(prefs.customFormat, forKey: Key.customFormat)
        defaults.set(prefs.showSeconds, forKey: Key.showSeconds)
        defaults.set(prefs.showIconInMenuBar, forKey: Key.showIconInMenuBar)
        defaults.set(prefs.menuBarDisplayMode.rawValue, forKey: Key.menuBarDisplayMode)
        if let menuBarMilestoneID = prefs.menuBarMilestoneID {
            defaults.set(menuBarMilestoneID.uuidString, forKey: Key.menuBarMilestoneID)
        } else {
            defaults.removeObject(forKey: Key.menuBarMilestoneID)
        }
        defaults.set(prefs.launchAtLogin, forKey: Key.launchAtLogin)
        defaults.set(prefs.notifyOnMilestone, forKey: Key.notifyOnMilestone)
        defaults.set(prefs.hasCompletedSetup, forKey: Key.hasCompletedSetup)

        if let selected = prefs.selectedMilestone {
            defaults.set(selected.since.timeIntervalSince1970, forKey: Key.since)
            defaults.set(selected.title, forKey: Key.title)
        }
    }
}
