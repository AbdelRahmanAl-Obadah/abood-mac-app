import SwiftUI
import AppKit

@main
struct NotchFlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(AppState.shared)
                .environmentObject(MediaManager.shared)
                .environmentObject(SystemMonitorManager.shared)
                .environmentObject(NotchManager.shared)
        }
    }
}
