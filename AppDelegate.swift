import AppKit
import SwiftUI
import ServiceManagement

class AppDelegate: NSObject, NSApplicationDelegate {
    var notchWindowController: NotchWindowController?
    var statusBarItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusBar()
        setupNotchWindow()
        startManagers()

        if AppState.shared.launchAtLogin {
            enableLaunchAtLogin()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        SystemMonitorManager.shared.stop()
        MediaManager.shared.stop()
    }

    private func startManagers() {
        MediaManager.shared.start()
        SystemMonitorManager.shared.start()
        LiveActivityManager.shared.start()
    }

    private func setupStatusBar() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem?.button {
            button.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "NotchFlow")
            button.image?.size = NSSize(width: 16, height: 16)
            button.action = #selector(statusBarClicked)
            button.target = self
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Settings", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit NotchFlow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusBarItem?.menu = menu
    }

    private func setupNotchWindow() {
        notchWindowController = NotchWindowController()
        notchWindowController?.showWindow(nil)
    }

    @objc private func statusBarClicked() {
        statusBarItem?.menu?.popUp(positioning: nil, at: NSPoint(x: 0, y: 0), in: statusBarItem?.button)
    }

    @objc func openSettings() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if #available(macOS 14.0, *) {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } else {
            NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        }
    }

    private func enableLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            try? SMAppService.mainApp.register()
        }
    }
}
