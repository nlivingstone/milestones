import AppKit
import SwiftUI

@main
struct MilestonesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel()
                .environment(model)
        } label: {
            MenuBarLabel()
                .environment(model)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        Task { @MainActor in
            if CommandLine.arguments.contains("--settings") {
                WindowPresenter.shared.showSettings()
            } else if CommandLine.arguments.contains("--onboarding") {
                WindowPresenter.shared.showOnboarding()
            } else {
                WindowPresenter.shared.showOnboardingIfNeeded()
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        Task { @MainActor in
            if AppModel.shared.preferences.hasCompletedSetup {
                WindowPresenter.shared.showSettings()
            } else {
                WindowPresenter.shared.showOnboarding()
            }
        }
        return false
    }
}
