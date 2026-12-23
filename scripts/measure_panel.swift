import AppKit
import SwiftUI

@main
enum MeasurePanel {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let model = AppModel.shared
        var calendar = Calendar.current
        let since = calendar.date(from: DateComponents(year: 2026, month: 3, day: 31, hour: 0, minute: 0)) ?? Date()
        let second = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 0, minute: 0)) ?? Date()
        let first = TrackedMilestone(title: "HRT", since: since, icon: "syringe.fill")
        let other = TrackedMilestone(title: "Smoke-free", since: second, icon: "heart.fill")
        model.preferences.milestones = [first, other]
        model.preferences.hasCompletedSetup = true
        model.now = Date()

        let firstSize = fittingSize(for: first.id, model: model)
        let secondSize = fittingSize(for: other.id, model: model)
        print("HRT fitting: \(firstSize)")
        print("Smoke-free fitting: \(secondSize)")
        print("height delta: \(abs(firstSize.height - secondSize.height))")
        exit(firstSize.height == secondSize.height ? 0 : 1)
    }

    @MainActor
    static func fittingSize(for id: UUID, model: AppModel) -> NSSize {
        model.preferences.selectedID = id
        let hosting = NSHostingView(rootView: MenuBarPanel().environment(model))
        hosting.frame = NSRect(x: 0, y: 0, width: 332, height: 10)
        let window = NSWindow(
            contentRect: hosting.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = hosting
        window.orderFrontRegardless()
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        let size = hosting.fittingSize
        window.orderOut(nil)
        return size
    }
}
