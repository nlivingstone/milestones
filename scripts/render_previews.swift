import AppKit
import SwiftUI

@main
enum PreviewRenderer {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let output = URL(fileURLWithPath: CommandLine.arguments.count > 1
            ? CommandLine.arguments[1]
            : FileManager.default.currentDirectoryPath)

        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let model = AppModel.shared
        var calendar = Calendar.current
        calendar.timeZone = .current
        let since = calendar.date(from: DateComponents(year: 2026, month: 3, day: 31, hour: 0, minute: 0)) ?? Date()
        let second = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 0, minute: 0)) ?? Date()

        let smokeFree = TrackedMilestone(title: "HRT", since: since, icon: "syringe.fill")
        let running = TrackedMilestone(title: "Smoke-free", since: second, icon: "heart.fill")
        model.preferences.milestones = [smokeFree, running]
        model.preferences.selectedID = smokeFree.id
        model.preferences.displayFormat = .monthsDaysTotal
        model.preferences.hasCompletedSetup = true
        model.preferences.showIconInMenuBar = true
        model.now = Date()

        render(
            MenuBarPanel().environment(model),
            size: NSSize(width: 332, height: 430),
            to: output.appendingPathComponent("panel.png")
        )
        model.preferences.selectedID = running.id
        render(
            MenuBarPanel().environment(model),
            size: NSSize(width: 332, height: 430),
            to: output.appendingPathComponent("panel-switched.png")
        )
        model.preferences.selectedID = smokeFree.id

        model.preferences.hasCompletedSetup = false
        model.preferences.milestones = []
        model.importedSuggestion = TimeSinceImport(
            since: since,
            title: "Smoke-free",
            displayFormat: .monthsDaysTotal,
            customFormat: "{months}M {days}D ({total_days})"
        )

        render(
            OnboardingView().environment(model),
            size: NSSize(width: 460, height: 700),
            to: output.appendingPathComponent("onboarding.png")
        )

        model.preferences.milestones = [smokeFree, running]
        model.preferences.selectedID = smokeFree.id
        model.preferences.hasCompletedSetup = true
        render(
            SettingsView().environment(model),
            size: NSSize(width: 680, height: 620),
            to: output.appendingPathComponent("settings.png")
        )

        print("Rendered previews to \(output.path)")
        exit(0)
    }

    static func render<Content: View>(_ content: Content, size: NSSize, to url: URL) {
        let hosting = NSHostingView(rootView: content)
        hosting.frame = NSRect(origin: .zero, size: size)

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = hosting
        window.setContentSize(size)
        window.orderFrontRegardless()
        window.displayIfNeeded()
        hosting.layoutSubtreeIfNeeded()

        RunLoop.current.run(until: Date().addingTimeInterval(0.25))

        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else {
            fputs("Failed to create bitmap for \(url.lastPathComponent)\n", stderr)
            return
        }
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            fputs("Failed to encode \(url.lastPathComponent)\n", stderr)
            return
        }
        try? data.write(to: url)
        window.orderOut(nil)
    }
}
