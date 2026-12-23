import AppKit
import SwiftUI

private enum SettingsRoute: Hashable {
    case milestones
    case milestone(UUID)
    case general
    case about
}

private enum SettingsChrome {
    static let cardRadius: CGFloat = 12
    static let cardFill = Color.primary.opacity(0.035)
    static let cardBorder = Color.primary.opacity(0.12)
    static let rowSeparator = Color.primary.opacity(0.08)
    static let groupSpacing: CGFloat = 16
    static let contentInset: CGFloat = 20
    static let sidebarWidth: CGFloat = 248
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var customFormat = ""
    @State private var customError: String?
    @State private var search = ""
    @State private var history: [SettingsRoute]
    @State private var historyIndex = 0
    @State private var hoveredMilestoneID: UUID?
    @State private var addHovered = false
    @State private var updateStatus: UpdateStatus = .checking

    init(startsOnGeneral: Bool = false, startsOnAbout: Bool = false, previewMilestoneID: UUID? = nil) {
        if let previewMilestoneID {
            _history = State(initialValue: [.milestone(previewMilestoneID)])
        } else if startsOnAbout {
            _history = State(initialValue: [.about])
        } else {
            _history = State(initialValue: [startsOnGeneral ? .general : .milestones])
        }
    }

    private var route: SettingsRoute {
        history[historyIndex]
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar(removing: .sidebarToggle)
        .frame(minWidth: 860, minHeight: 620)
        .onAppear {
            customFormat = model.preferences.customFormat
        }
        .onChange(of: model.preferences.milestones.map(\.id)) { _, ids in
            if case .milestone(let id) = route, !ids.contains(id) {
                navigate(to: .milestones)
            }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsSearchField(text: $search)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 12)

            VStack(spacing: 2) {
                if matchesSearch("General") || matchesSearch("Launch") || matchesSearch("Menu") || matchesSearch("Notifications") {
                    sidebarRow(
                        title: "General",
                        symbol: "gearshape.fill",
                        tint: Color(white: 0.56),
                        route: .general,
                        selected: sidebarIsSelected(.general)
                    )
                }
                if matchesSearch("Milestones") || (!search.isEmpty && !matchingMilestones.isEmpty) {
                    sidebarRow(
                        title: "Milestones",
                        symbol: "flag.fill",
                        tint: Color(red: 0.95, green: 0.58, blue: 0.18),
                        route: .milestones,
                        selected: sidebarIsSelected(.milestones)
                    )
                }
                if !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ForEach(matchingMilestones) { milestone in
                        sidebarRow(
                            title: milestone.displayTitle,
                            symbol: milestone.icon,
                            tint: Color(red: 0.35, green: 0.52, blue: 0.86),
                            route: .milestone(milestone.id),
                            selected: route == .milestone(milestone.id)
                        )
                    }
                }
                if matchesSearch("About") || matchesSearch("Version") || matchesSearch("Build") || matchesSearch("Copyright") || matchesSearch("Update") {
                    sidebarRow(
                        title: "About",
                        symbol: "info.circle.fill",
                        tint: Color(red: 0.35, green: 0.56, blue: 0.86),
                        route: .about,
                        selected: sidebarIsSelected(.about)
                    )
                }
            }
            .padding(.horizontal, 10)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationSplitViewColumnWidth(min: 220, ideal: SettingsChrome.sidebarWidth, max: 280)
    }

    private func sidebarIsSelected(_ item: SettingsRoute) -> Bool {
        switch (item, route) {
        case (.milestones, .milestones), (.milestones, .milestone), (.general, .general), (.about, .about):
            return true
        default:
            return false
        }
    }

    private var matchingMilestones: [TrackedMilestone] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return model.preferences.milestones.filter {
            $0.displayTitle.localizedCaseInsensitiveContains(query)
        }
    }

    private func matchesSearch(_ value: String) -> Bool {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || value.localizedCaseInsensitiveContains(query)
    }

    private func sidebarRow(title: String, symbol: String, tint: Color, route: SettingsRoute, selected: Bool) -> some View {
        Button {
            navigate(to: route)
        } label: {
            HStack(spacing: 8) {
                SettingsGlyph(symbol: symbol, tint: tint, size: 20)
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(selected ? Color.white : Color.primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var detail: some View {
        ScrollView {
            VStack(spacing: SettingsChrome.groupSpacing) {
                switch route {
                case .milestones:
                    milestonesHome
                case .milestone(let id):
                    if let milestone = model.preferences.milestones.first(where: { $0.id == id }) {
                        milestoneEditor(milestone)
                    }
                case .general:
                    generalHome
                case .about:
                    aboutHome
                }
            }
            .padding(.horizontal, SettingsChrome.contentInset)
            .padding(.top, 4)
            .padding(.bottom, 28)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button {
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(historyIndex == 0)
                .help("Back")

                Button {
                    goForward()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(historyIndex >= history.count - 1)
                .help("Forward")
            }
        }
    }

    private var milestonesHome: some View {
        VStack(spacing: SettingsChrome.groupSpacing) {
            SettingsHero(
                symbol: "flag.fill",
                tint: Color(red: 0.95, green: 0.58, blue: 0.18),
                title: "Milestones",
                subtitle: "Add, edit, and organize the dates you want to track."
            )

            SettingsGroup {
                ForEach(Array(model.preferences.milestones.enumerated()), id: \.element.id) { index, milestone in
                    if index > 0 { SettingsDivider(inset: 48) }
                    Button {
                        model.selectMilestone(milestone.id)
                        navigate(to: .milestone(milestone.id))
                    } label: {
                        HStack(spacing: 12) {
                            SettingsGlyph(
                                symbol: milestone.icon,
                                tint: Color(red: 0.35, green: 0.52, blue: 0.86),
                                size: 26
                            )
                            VStack(alignment: .leading, spacing: 1) {
                                Text(milestone.displayTitle)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.primary)
                                Text(milestone.since, format: .dateTime.month(.abbreviated).day().year())
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(hoveredMilestoneID == milestone.id ? Color.primary.opacity(0.05) : Color.clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        hoveredMilestoneID = hovering ? milestone.id : (hoveredMilestoneID == milestone.id ? nil : hoveredMilestoneID)
                    }
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            deleteMilestone(milestone.id)
                        }
                        .disabled(model.preferences.milestones.count < 2)
                    }
                }
            }

            SettingsGroup {
                Button {
                    let created = model.addMilestone()
                    navigate(to: .milestone(created.id))
                } label: {
                    HStack(spacing: 12) {
                        SettingsGlyph(symbol: "plus", tint: Color.accentColor, size: 26)
                        Text("Add Milestone")
                            .font(.system(size: 13))
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(addHovered ? Color.primary.opacity(0.05) : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { addHovered = $0 }
            }
        }
    }

    private func milestoneEditor(_ milestone: TrackedMilestone) -> some View {
        VStack(spacing: SettingsChrome.groupSpacing) {
            SettingsHero(
                symbol: milestone.icon,
                tint: Color(red: 0.35, green: 0.52, blue: 0.86),
                title: milestone.displayTitle,
                subtitle: "Name, start date, and icon for this milestone.",
                compact: true
            )

            SettingsGroup {
                SettingsLabeledRow(title: "Name") {
                    TextField("Smoke-free", text: titleBinding(for: milestone))
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 220)
                }
            }

            SettingsGroup {
                MilestoneDateTimePicker(date: sinceBinding(for: milestone))
            }

            SettingsGroup {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Icon")
                        .font(.system(size: 13))
                    IconPicker(selection: iconBinding(for: milestone))
                }
                .padding(14)
            }

            if model.preferences.milestones.count > 1 {
                SettingsGroup {
                    Button(role: .destructive) {
                        deleteMilestone(milestone.id)
                    } label: {
                        Text("Delete Milestone")
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 36)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }
            }
        }
    }

    private var generalHome: some View {
        VStack(spacing: SettingsChrome.groupSpacing) {
            SettingsHero(
                symbol: "gearshape.fill",
                tint: Color(white: 0.56),
                title: "General",
                subtitle: "Manage startup, the menu bar, and milestone notifications."
            )

            SettingsGroup {
                SettingsToggleRow(title: "Launch at login", isOn: launchBinding)
            }

            SettingsGroup {
                SettingsPickerRow(title: "Show in menu bar", selection: menuBarDisplayBinding) {
                    ForEach(MenuBarDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                if model.preferences.menuBarDisplayMode == .milestone {
                    SettingsDivider()
                    SettingsPickerRow(title: "Milestone", selection: menuBarMilestoneBinding) {
                        ForEach(model.preferences.milestones) { milestone in
                            Text(milestone.displayTitle).tag(milestone.id)
                        }
                    }
                }

                SettingsDivider()
                SettingsPickerRow(title: "Format", selection: formatBinding) {
                    ForEach(DisplayFormat.allCases) { format in
                        Text(format.title).tag(format)
                    }
                }

                if model.preferences.displayFormat == .custom {
                    SettingsDivider()
                    SettingsLabeledRow(title: "Template") {
                        TextField("{months}M {days}D ({total_days})", text: $customFormat)
                            .textFieldStyle(.plain)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 240)
                            .onChange(of: customFormat) { _, newValue in
                                customError = DisplayFormat.validateCustom(newValue)
                                if customError == nil {
                                    model.updateCustomFormat(newValue)
                                }
                            }
                    }
                    if let customError {
                        SettingsDivider()
                        Text(customError)
                            .font(.system(size: 11))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                    }
                }

                SettingsDivider()
                SettingsToggleRow(title: "Show milestone icon", isOn: iconInMenuBarBinding)
                SettingsDivider()
                SettingsToggleRow(title: "Show seconds", isOn: secondsBinding)
                    .disabled(model.preferences.displayFormat == .custom)
                SettingsDivider()
                SettingsLabeledRow(title: "Preview") {
                    menuBarPreview
                        .foregroundStyle(.secondary)
                }
            }

            SettingsGroup {
                SettingsToggleRow(title: "Notify when a milestone is reached", isOn: notifyBinding)
                if let settingsError = model.settingsError {
                    SettingsDivider()
                    Text(settingsError)
                        .font(.system(size: 11))
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
            }
        }
    }

    private var aboutHome: some View {
        VStack(spacing: SettingsChrome.groupSpacing) {
            AboutHero(status: updateStatus)

            SettingsGroup {
                SettingsUpdateRow(status: updateStatus) {
                    Task { await refreshUpdateStatus() }
                }
            }

            SettingsGroup {
                SettingsValueRow(title: "Version", value: AppInfo.version)
                SettingsDivider()
                SettingsValueRow(title: "Build", value: AppInfo.build)
                SettingsDivider()
                SettingsValueRow(title: "Latest Release", value: updateStatus.latestVersionLabel)
                SettingsDivider()
                SettingsValueRow(title: "Identifier", value: AppInfo.bundleIdentifier)
                SettingsDivider()
                SettingsValueRow(title: "Requires", value: "macOS \(AppInfo.minimumSystemVersion) or later")
            }

            SettingsGroup {
                SettingsLinkRow(title: "Website", value: "GitHub") {
                    AppInfo.open(AppInfo.repositoryURL)
                }
                SettingsDivider()
                SettingsLinkRow(title: "Download", value: updateStatus.downloadLabel) {
                    AppInfo.open(AppInfo.latestReleaseURL)
                }
            }

            if !AppInfo.copyright.isEmpty {
                Text(AppInfo.copyright)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .task {
            await refreshUpdateStatus()
        }
    }

    private func refreshUpdateStatus() async {
        updateStatus = .checking
        do {
            let latest = try await AppUpdateChecker.latestVersion()
            if AppUpdateChecker.isNewer(latest, than: AppInfo.version) {
                updateStatus = .updateAvailable(latest)
            } else {
                updateStatus = .upToDate(latest)
            }
        } catch {
            updateStatus = .unavailable
        }
    }

    @ViewBuilder
    private var menuBarPreview: some View {
        if model.preferences.menuBarDisplayMode == .appIcon {
            HStack(spacing: 6) {
                Image(nsImage: MenuBarIcon.template(size: 16))
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 16, height: 16)
                Text("Hover to show the selected milestone")
                    .font(.system(size: 11))
            }
        } else {
            HStack(spacing: 6) {
                if model.preferences.showIconInMenuBar, let icon = model.menuBarIcon {
                    MilestoneIconImage(symbol: icon, size: 12)
                }
                Text(preview)
                    .monospacedDigit()
            }
        }
    }

    private var preview: String {
        guard let milestone = model.menuBarMilestone else { return model.menuBarTitle }
        return model.preferences.displayFormat.render(
            ElapsedTime.between(milestone.since, model.now),
            customTemplate: model.preferences.customFormat,
            showSeconds: model.preferences.showSeconds
        )
    }

    private func navigate(to route: SettingsRoute) {
        if history[historyIndex] == route { return }
        if historyIndex < history.count - 1 {
            history = Array(history.prefix(historyIndex + 1))
        }
        history.append(route)
        historyIndex = history.count - 1
    }

    private func goBack() {
        guard historyIndex > 0 else { return }
        historyIndex -= 1
    }

    private func goForward() {
        guard historyIndex < history.count - 1 else { return }
        historyIndex += 1
    }

    private func deleteMilestone(_ id: UUID) {
        model.deleteMilestone(id)
        navigate(to: .milestones)
    }

    private func titleBinding(for milestone: TrackedMilestone) -> Binding<String> {
        Binding(
            get: { model.preferences.milestones.first(where: { $0.id == milestone.id })?.title ?? milestone.title },
            set: { newValue in
                guard var current = model.preferences.milestones.first(where: { $0.id == milestone.id }) else { return }
                current.title = newValue
                model.updateMilestone(current)
            }
        )
    }

    private func sinceBinding(for milestone: TrackedMilestone) -> Binding<Date> {
        Binding(
            get: { model.preferences.milestones.first(where: { $0.id == milestone.id })?.since ?? milestone.since },
            set: { newValue in
                guard var current = model.preferences.milestones.first(where: { $0.id == milestone.id }) else { return }
                current.since = newValue
                model.updateMilestone(current)
            }
        )
    }

    private func iconBinding(for milestone: TrackedMilestone) -> Binding<String> {
        Binding(
            get: { model.preferences.milestones.first(where: { $0.id == milestone.id })?.icon ?? milestone.icon },
            set: { newValue in
                guard var current = model.preferences.milestones.first(where: { $0.id == milestone.id }) else { return }
                current.icon = newValue
                model.updateMilestone(current)
            }
        )
    }

    private var formatBinding: Binding<DisplayFormat> {
        Binding(
            get: { model.preferences.displayFormat },
            set: { model.updateFormat($0) }
        )
    }

    private var secondsBinding: Binding<Bool> {
        Binding(
            get: { model.preferences.showSeconds },
            set: { model.updateShowSeconds($0) }
        )
    }

    private var iconInMenuBarBinding: Binding<Bool> {
        Binding(
            get: { model.preferences.showIconInMenuBar },
            set: { model.updateShowIconInMenuBar($0) }
        )
    }

    private var menuBarDisplayBinding: Binding<MenuBarDisplayMode> {
        Binding(
            get: { model.preferences.menuBarDisplayMode },
            set: { model.updateMenuBarDisplayMode($0) }
        )
    }

    private var menuBarMilestoneBinding: Binding<UUID> {
        Binding(
            get: {
                model.preferences.menuBarMilestoneID
                    ?? model.selectedMilestone?.id
                    ?? model.preferences.milestones.first?.id
                    ?? UUID()
            },
            set: { model.updateMenuBarMilestone($0) }
        )
    }

    private var launchBinding: Binding<Bool> {
        Binding(
            get: { model.preferences.launchAtLogin },
            set: { model.updateLaunchAtLogin($0) }
        )
    }

    private var notifyBinding: Binding<Bool> {
        Binding(
            get: { model.preferences.notifyOnMilestone },
            set: { model.updateNotifyOnMilestone($0) }
        )
    }
}

private struct SettingsSearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("Search", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
        }
        .padding(.horizontal, 8)
        .frame(height: 28)
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

private enum AppInfo {
    static var name: String {
        string(for: "CFBundleDisplayName") ?? string(for: "CFBundleName") ?? "Milestones"
    }

    static var version: String {
        string(for: "CFBundleShortVersionString") ?? "—"
    }

    static var build: String {
        string(for: "CFBundleVersion") ?? "—"
    }

    static var copyright: String {
        string(for: "NSHumanReadableCopyright") ?? ""
    }

    static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.neil.milestones"
    }

    static var minimumSystemVersion: String {
        string(for: "LSMinimumSystemVersion") ?? "14.0"
    }

    static var icon: NSImage {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSApp.applicationIconImage ?? NSImage(size: NSSize(width: 128, height: 128))
    }

    static let repositoryURL = URL(string: "https://github.com/nlivingstone/milestones")!
    static let latestReleaseURL = URL(string: "https://github.com/nlivingstone/milestones/releases/latest")!

    static func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    private static func string(for key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}

private enum UpdateStatus: Equatable {
    case checking
    case upToDate(String)
    case updateAvailable(String)
    case unavailable

    var heroCaption: String {
        switch self {
        case .checking:
            return "Version \(AppInfo.version)"
        case .upToDate:
            return "Version \(AppInfo.version) · Up to Date"
        case .updateAvailable(let latest):
            return "Version \(AppInfo.version) · \(latest) Available"
        case .unavailable:
            return "Version \(AppInfo.version)"
        }
    }

    var latestVersionLabel: String {
        switch self {
        case .checking:
            return "Checking…"
        case .upToDate(let latest), .updateAvailable(let latest):
            return latest
        case .unavailable:
            return "Unavailable"
        }
    }

    var downloadLabel: String {
        switch self {
        case .updateAvailable:
            return "Update"
        default:
            return "Latest"
        }
    }
}

private enum AppUpdateChecker {
    private static let latestAPI = URL(string: "https://api.github.com/repos/nlivingstone/milestones/releases/latest")!

    static func latestVersion() async throws -> String {
        var request = URLRequest(url: latestAPI)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Milestones/\(AppInfo.version)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 12

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
        return normalize(release.tagName)
    }

    static func isNewer(_ latest: String, than current: String) -> Bool {
        normalize(latest).compare(normalize(current), options: .numeric) == .orderedDescending
    }

    private static func normalize(_ version: String) -> String {
        version.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
    }

    private struct GitHubRelease: Decodable {
        let tagName: String

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
        }
    }
}

private struct AboutHero: View {
    var status: UpdateStatus

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: AppInfo.icon)
                .resizable()
                .interpolation(.high)
                .frame(width: 72, height: 72)
            Text(AppInfo.name)
                .font(.system(size: 26, weight: .bold))
            Text(status.heroCaption)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 22)
        .settingsCard()
    }
}

private struct SettingsUpdateRow: View {
    let status: UpdateStatus
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if status == .unavailable {
                Button("Try Again", action: retry)
                    .buttonStyle(.borderless)
                    .font(.system(size: 12))
            } else if case .updateAvailable = status {
                Button("Download") {
                    AppInfo.open(AppInfo.latestReleaseURL)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            } else if status == .checking {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
    }

    private var icon: String {
        switch status {
        case .checking:
            return "arrow.triangle.2.circlepath"
        case .upToDate:
            return "checkmark.circle.fill"
        case .updateAvailable:
            return "arrow.down.circle.fill"
        case .unavailable:
            return "wifi.exclamationmark"
        }
    }

    private var tint: Color {
        switch status {
        case .checking, .unavailable:
            return .secondary
        case .upToDate:
            return Color(red: 0.30, green: 0.69, blue: 0.41)
        case .updateAvailable:
            return Color(red: 0.95, green: 0.58, blue: 0.18)
        }
    }

    private var title: String {
        switch status {
        case .checking:
            return "Checking for Updates"
        case .upToDate:
            return "Milestones is up to date"
        case .updateAvailable:
            return "Update Available"
        case .unavailable:
            return "Couldn’t check for updates"
        }
    }

    private var detail: String {
        switch status {
        case .checking:
            return "Looking up the latest release on GitHub."
        case .upToDate(let latest):
            return "You’re running the latest release, \(latest)."
        case .updateAvailable(let latest):
            return "Version \(latest) is available to download."
        case .unavailable:
            return "Connect to the internet and try again."
        }
    }
}

private struct SettingsHero: View {
    let symbol: String
    let tint: Color
    let title: String
    let subtitle: String
    var compact: Bool = false

    var body: some View {
        VStack(spacing: compact ? 8 : 10) {
            SettingsGlyph(symbol: symbol, tint: tint, size: compact ? 56 : 72)
            Text(title)
                .font(.system(size: compact ? 22 : 26, weight: .bold))
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, compact ? 18 : 22)
        .settingsCard()
    }
}

private struct SettingsGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .settingsCard()
    }
}

private struct SettingsDivider: View {
    var inset: CGFloat = 12

    var body: some View {
        Rectangle()
            .fill(SettingsChrome.rowSeparator)
            .frame(height: 1)
            .padding(.leading, inset)
    }
}

private struct SettingsLabeledRow<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13))
            Spacer(minLength: 8)
            content
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 36)
    }
}

private struct SettingsValueRow: View {
    let title: String
    let value: String

    var body: some View {
        SettingsLabeledRow(title: title) {
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .lineLimit(1)
        }
    }
}

private struct SettingsLinkRow: View {
    let title: String
    let value: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsLabeledRow(title: title) {
                HStack(spacing: 6) {
                    Text(value)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        SettingsLabeledRow(title: title) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

private struct SettingsPickerRow<Selection: Hashable, Content: View>: View {
    let title: String
    @Binding var selection: Selection
    @ViewBuilder var content: Content

    var body: some View {
        SettingsLabeledRow(title: title) {
            Picker(title, selection: $selection) {
                content
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .buttonStyle(.borderless)
            .fixedSize()
        }
    }
}

private struct SettingsGlyph: View {
    let symbol: String
    let tint: Color
    var size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(tint.gradient)
            Group {
                if symbol == MilestoneIcon.cigaretteSymbol {
                    MilestoneIconImage(symbol: symbol, size: size * 0.42)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: size * 0.46, weight: .semibold))
                }
            }
            .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

private extension View {
    func settingsCard() -> some View {
        background(SettingsChrome.cardFill, in: RoundedRectangle(cornerRadius: SettingsChrome.cardRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SettingsChrome.cardRadius, style: .continuous)
                    .strokeBorder(SettingsChrome.cardBorder, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: SettingsChrome.cardRadius, style: .continuous))
    }
}
