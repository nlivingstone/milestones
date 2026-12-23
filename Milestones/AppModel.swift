import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    var now = Date()
    var preferences: Preferences
    var importedSuggestion: TimeSinceImport?
    var settingsError: String?
    var isMenuBarPanelOpen = false

    private var ticker: Timer?
    private var lastNotificationCheck = Date.distantPast

    var selectedMilestone: TrackedMilestone? {
        preferences.selectedMilestone
    }

    var menuBarMilestone: TrackedMilestone? {
        if preferences.menuBarDisplayMode == .milestone,
           let id = preferences.menuBarMilestoneID,
           let match = preferences.milestones.first(where: { $0.id == id }) {
            return match
        }
        return selectedMilestone
    }

    var showsMilestoneInMenuBar: Bool {
        preferences.menuBarDisplayMode == .milestone
    }

    var since: Date {
        selectedMilestone?.since ?? now
    }

    var elapsed: ElapsedTime {
        ElapsedTime.between(since, now)
    }

    var milestoneProgress: MilestoneProgress {
        MilestoneProgress.make(start: since, now: now)
    }

    var menuBarTitle: String {
        guard preferences.hasCompletedSetup, let milestone = menuBarMilestone else {
            return "Milestones"
        }
        return preferences.displayFormat.menuBarTitle(
            elapsed: ElapsedTime.between(milestone.since, now),
            label: "",
            customTemplate: preferences.customFormat,
            showSeconds: preferences.showSeconds
        )
    }

    var menuBarIcon: String? {
        guard preferences.showIconInMenuBar else { return nil }
        return menuBarMilestone?.icon
    }

    var menuBarReservedWidth: CGFloat {
        let font = NSFont.menuBarFont(ofSize: NSFont.systemFontSize)
        let titles = preferences.milestones.map { milestone in
            preferences.displayFormat.menuBarTitle(
                elapsed: ElapsedTime.between(milestone.since, now),
                label: "",
                customTemplate: preferences.customFormat,
                showSeconds: preferences.showSeconds
            )
        }
        let textWidth = titles
            .map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            .max() ?? 0
        let iconWidth: CGFloat = menuBarIcon == nil ? 0 : 18
        return ceil(max(textWidth + iconWidth, 24))
    }

    var tooltip: String {
        guard preferences.hasCompletedSetup, let milestone = menuBarMilestone else {
            return "Set up Milestones"
        }
        let elapsed = ElapsedTime.between(milestone.since, now)
        if elapsed.isFuture {
            return "\(milestone.displayTitle) starts \(Self.fullDate.string(from: milestone.since))"
        }
        return "\(milestone.displayTitle): \(DisplayFormat.long.render(elapsed, customTemplate: "", showSeconds: true))"
    }

    var headline: String {
        headline(for: elapsed)
    }

    var headlineUnit: String {
        headlineUnit(for: elapsed)
    }

    var breakdown: String {
        DisplayFormat.long.render(elapsed, customTemplate: "", showSeconds: false)
    }

    private init() {
        preferences = PreferencesStore.load()
        if !preferences.hasCompletedSetup {
            importedSuggestion = TimeSinceImport.loadFromDefaultLocation()
            if let imported = importedSuggestion {
                let milestone = TrackedMilestone(
                    title: imported.title,
                    since: imported.since,
                    icon: MilestoneIcon.suggested(for: imported.title)
                )
                preferences.milestones = [milestone]
                preferences.selectedID = milestone.id
                preferences.displayFormat = imported.displayFormat
                preferences.customFormat = imported.customFormat
                preferences.hasCompletedSetup = true
                PreferencesStore.save(preferences)
                importedSuggestion = nil
            }
        }
        startTicker()
        publishWidgetSnapshot()
        MilestoneNotifier.shared.start()
        MilestoneNotifier.shared.sync(
            milestones: preferences.milestones,
            enabled: preferences.notifyOnMilestone
        )
    }

    func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.now = Date()
                if self.now.timeIntervalSince(self.lastNotificationCheck) >= 15 {
                    self.lastNotificationCheck = self.now
                    MilestoneNotifier.shared.sync(
                        milestones: self.preferences.milestones,
                        enabled: self.preferences.notifyOnMilestone
                    )
                }
            }
        }
        timer.tolerance = 0.15
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    func completeSetup(since: Date, title: String, icon: String) {
        let resolvedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let milestone = TrackedMilestone(
            title: resolvedTitle.isEmpty ? "Smoke-free" : resolvedTitle,
            since: since,
            icon: icon
        )
        preferences.milestones = [milestone]
        preferences.selectedID = milestone.id
        if let imported = importedSuggestion {
            preferences.displayFormat = imported.displayFormat
            preferences.customFormat = imported.customFormat
        }
        preferences.hasCompletedSetup = true
        persist()
        importedSuggestion = nil
    }

    func selectMilestone(_ id: UUID) {
        guard preferences.milestones.contains(where: { $0.id == id }) else { return }
        preferences.selectedID = id
        persist()
    }

    @discardableResult
    func addMilestone(
        title: String = "New milestone",
        since: Date = Date(),
        icon: String = MilestoneIcon.defaultSymbol
    ) -> TrackedMilestone {
        let milestone = TrackedMilestone(title: title, since: since, icon: icon)
        preferences.milestones.append(milestone)
        preferences.selectedID = milestone.id
        preferences.hasCompletedSetup = true
        persist()
        return milestone
    }

    func updateSelected(_ mutate: (inout TrackedMilestone) -> Void) {
        guard let id = selectedMilestone?.id,
              let index = preferences.milestones.firstIndex(where: { $0.id == id }) else { return }
        mutate(&preferences.milestones[index])
        preferences.milestones[index].icon = MilestoneIcon.sanitized(preferences.milestones[index].icon)
        persist()
    }

    func updateMilestone(_ milestone: TrackedMilestone) {
        guard let index = preferences.milestones.firstIndex(where: { $0.id == milestone.id }) else { return }
        var copy = milestone
        copy.icon = MilestoneIcon.sanitized(copy.icon)
        preferences.milestones[index] = copy
        persist()
    }

    func deleteMilestone(_ id: UUID) {
        guard preferences.milestones.count > 1 else { return }
        preferences.milestones.removeAll { $0.id == id }
        if preferences.selectedID == id {
            preferences.selectedID = preferences.milestones.first?.id
        }
        if preferences.menuBarMilestoneID == id {
            preferences.menuBarMilestoneID = preferences.selectedID
        }
        persist()
    }

    func moveMilestones(from offsets: IndexSet, to destination: Int) {
        var items = preferences.milestones
        let moving = offsets.sorted().map { items[$0] }
        for index in offsets.sorted(by: >) {
            items.remove(at: index)
        }
        let adjusted = destination - offsets.filter { $0 < destination }.count
        items.insert(contentsOf: moving, at: max(0, min(adjusted, items.count)))
        preferences.milestones = items
        persist()
    }

    func updateFormat(_ format: DisplayFormat) {
        preferences.displayFormat = format
        persist()
    }

    func updateCustomFormat(_ template: String) {
        preferences.customFormat = template
        persist()
    }

    func updateShowSeconds(_ show: Bool) {
        preferences.showSeconds = show
        persist()
    }

    func updateShowIconInMenuBar(_ show: Bool) {
        preferences.showIconInMenuBar = show
        persist()
    }

    func updateMenuBarDisplayMode(_ mode: MenuBarDisplayMode) {
        preferences.menuBarDisplayMode = mode
        if mode == .milestone, preferences.menuBarMilestoneID == nil {
            preferences.menuBarMilestoneID = preferences.selectedID ?? preferences.milestones.first?.id
        }
        persist()
    }

    func updateMenuBarMilestone(_ id: UUID) {
        guard preferences.milestones.contains(where: { $0.id == id }) else { return }
        preferences.menuBarMilestoneID = id
        persist()
    }

    func updateLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAtLogin.setEnabled(enabled)
            preferences.launchAtLogin = enabled
            settingsError = nil
            persist()
        } catch {
            settingsError = "Couldn’t update launch at login."
            preferences.launchAtLogin = LaunchAtLogin.isEnabled
        }
    }

    func copyElapsed() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(tooltip, forType: .string)
    }

    func elapsed(for milestone: TrackedMilestone) -> ElapsedTime {
        ElapsedTime.between(milestone.since, now)
    }

    func compactElapsed(for milestone: TrackedMilestone) -> String {
        let elapsed = elapsed(for: milestone)
        if elapsed.isFuture {
            return "Soon"
        }
        if elapsed.totalDays == 0 {
            if elapsed.hours > 0 {
                return "\(elapsed.hours)h"
            }
            return "\(elapsed.minutes)m"
        }
        return preferences.displayFormat.render(
            elapsed,
            customTemplate: preferences.customFormat,
            showSeconds: false
        )
    }

    func updateNotifyOnMilestone(_ enabled: Bool) {
        preferences.notifyOnMilestone = enabled
        persist()
    }

    func persist() {
        PreferencesStore.save(preferences)
        publishWidgetSnapshot()
        MilestoneNotifier.shared.sync(
            milestones: preferences.milestones,
            enabled: preferences.notifyOnMilestone
        )
    }

    private func publishWidgetSnapshot() {
        WidgetSnapshotStore.save(
            WidgetSnapshot(
                milestones: preferences.milestones,
                selectedID: preferences.selectedID,
                displayFormat: preferences.displayFormat,
                customFormat: preferences.customFormat,
                updatedAt: Date()
            )
        )
        WidgetSnapshotStore.reloadTimelines()
    }

    private func headline(for elapsed: ElapsedTime) -> String {
        if elapsed.isFuture { return "Not yet" }
        if elapsed.totalDays >= 1 { return "\(elapsed.totalDays)" }
        if elapsed.hours >= 1 { return "\(elapsed.hours)" }
        if elapsed.minutes >= 1 { return "\(elapsed.minutes)" }
        return "\(elapsed.seconds)"
    }

    private func headlineUnit(for elapsed: ElapsedTime) -> String {
        if elapsed.isFuture { return "until start" }
        if elapsed.totalDays >= 1 { return elapsed.totalDays == 1 ? "day" : "days" }
        if elapsed.hours >= 1 { return elapsed.hours == 1 ? "hour" : "hours" }
        if elapsed.minutes >= 1 { return elapsed.minutes == 1 ? "minute" : "minutes" }
        return elapsed.seconds == 1 ? "second" : "seconds"
    }

    static let fullDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter
    }()

    static let mediumDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
