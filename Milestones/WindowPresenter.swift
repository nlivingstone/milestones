import AppKit
import SwiftUI

@MainActor
final class WindowPresenter: NSObject, NSWindowDelegate {
    static let shared = WindowPresenter()

    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?

    func showOnboardingIfNeeded() {
        guard !AppModel.shared.preferences.hasCompletedSetup else { return }
        showOnboarding()
    }

    func showOnboarding() {
        if let onboardingWindow {
            present(onboardingWindow)
            return
        }

        let view = OnboardingView()
            .environment(AppModel.shared)
        let window = makeWindow(
            title: "Welcome to Milestones",
            size: NSSize(width: 480, height: 620),
            view: view
        )
        window.delegate = self
        onboardingWindow = window
        present(window)
    }

    func showSettings() {
        if let settingsWindow {
            present(settingsWindow)
            return
        }

        let view = SettingsView()
            .environment(AppModel.shared)
        let window = makeWindow(
            title: "",
            size: NSSize(width: 960, height: 760),
            view: view
        )
        window.styleMask.insert(.resizable)
        window.styleMask.insert(.fullSizeContentView)
        window.title = ""
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none
        window.toolbarStyle = .unified
        window.minSize = NSSize(width: 860, height: 620)
        window.delegate = self
        settingsWindow = window
        present(window)
        hideSettingsTitle(window)
    }

    func closeOnboarding() {
        onboardingWindow?.close()
        onboardingWindow = nil
    }

    func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window == settingsWindow else { return }
        hideSettingsTitle(window)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window == settingsWindow {
            settingsWindow = nil
        }
        if window == onboardingWindow {
            onboardingWindow = nil
        }
        restoreAccessoryPolicyIfIdle()
    }

    private func makeWindow<Content: View>(title: String, size: NSSize, view: Content) -> NSWindow {
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(size)
        window.isReleasedWhenClosed = false
        window.center()
        window.titlebarAppearsTransparent = title.isEmpty
        window.titleVisibility = title.isEmpty ? .hidden : .visible
        window.isMovableByWindowBackground = true
        return window
    }

    private func present(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        applyApplicationIcon()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        if window == settingsWindow {
            hideSettingsTitle(window)
        }
    }

    private func hideSettingsTitle(_ window: NSWindow) {
        window.title = ""
        window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none
        DispatchQueue.main.async {
            window.title = ""
            window.titleVisibility = .hidden
            window.titlebarSeparatorStyle = .none
        }
    }

    func restoreAccessoryPolicyIfIdle() {
        if settingsWindow == nil && onboardingWindow == nil {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private func applyApplicationIcon() {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = icon
        }
    }
}
