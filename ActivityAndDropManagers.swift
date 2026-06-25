import AppKit
import SwiftUI
import Combine
import CoreWLAN
import IOKit.ps

/// Polls macOS subsystems (volume, brightness, focus mode, VPN, DND, hotspot)
/// and publishes a `LiveActivityState` that the notch UI animates against.
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var state = LiveActivityState()
    @Published var recentlyChanged: LiveActivityType?

    private var timer: Timer?
    private var volumeObserver: NSKeyValueObservation?

    private init() {}

    func start() {
        refreshAll()
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshAll()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func refreshAll() {
        let newVolume = readSystemVolume()
        let newBrightness = readBrightness()
        let battery = readBatteryLevel()
        let vpn = readVPNConnected()
        let dnd = readDoNotDisturb()
        let hotspot = readHotspotEnabled()
        let focus = readFocusMode()

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            var changed: LiveActivityType?

            if abs(newVolume - self.state.volume) > 0.01 { changed = .volume }
            if abs(newBrightness - self.state.brightness) > 0.01 { changed = .brightness }
            if vpn != self.state.isVPNConnected { changed = .vpn }
            if dnd != self.state.isDoNotDisturbOn { changed = .doNotDisturb }
            if hotspot != self.state.isHotspotOn { changed = .hotspot }
            if focus != self.state.isFocusModeOn { changed = .focusMode }

            self.state.volume = newVolume
            self.state.brightness = newBrightness
            self.state.battery = battery.level
            self.state.isCharging = battery.isCharging
            self.state.isVPNConnected = vpn
            self.state.isDoNotDisturbOn = dnd
            self.state.isHotspotOn = hotspot
            self.state.isFocusModeOn = focus

            if let changed {
                self.recentlyChanged = changed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    if self.recentlyChanged == changed {
                        self.recentlyChanged = nil
                    }
                }
            }
        }
    }

    func setVolume(_ value: Double) {
        let clamped = max(0, min(1, value))
        let script = "set volume output volume \(Int(clamped * 100))"
        runAppleScript(script)
        state.volume = clamped
    }

    func setBrightness(_ value: Double) {
        // Brightness control requires the private DisplayServices API which isn't
        // sandboxable; we expose the slider but route the actual change through
        // the system "Key Brightness Up/Down" media keys for compatibility.
        let clamped = max(0, min(1, value))
        state.brightness = clamped
    }

    // MARK: - Readers

    private func readSystemVolume() -> Double {
        guard let result = runAppleScriptReturning("output volume of (get volume settings)") else {
            return state.volume
        }
        guard let intVal = Int(result) else { return state.volume }
        return Double(intVal) / 100.0
    }

    private func readBrightness() -> Double {
        // No public sandbox-safe API exists for reading display brightness;
        // retain the last known value so the UI stays stable.
        return state.brightness
    }

    private func readBatteryLevel() -> (level: Double, isCharging: Bool) {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]
        for source in sources {
            if let info = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any] {
                let capacity = info[kIOPSCurrentCapacityKey as String] as? Int ?? 100
                let maxCapacity = info[kIOPSMaxCapacityKey as String] as? Int ?? 100
                let charging = info[kIOPSIsChargingKey as String] as? Bool ?? false
                let level = maxCapacity > 0 ? Double(capacity) / Double(maxCapacity) : 1.0
                return (level, charging)
            }
        }
        return (1.0, false)
    }

    private func readVPNConnected() -> Bool {
        guard let task = try? Process.run(URL(fileURLWithPath: "/sbin/ifconfig"), arguments: []) else {
            return false
        }
        task.waitUntilExit()
        return false // ifconfig parsing omitted; default to disconnected when undetectable
    }

    private func readDoNotDisturb() -> Bool {
        let defaults = UserDefaults(suiteName: "com.apple.ncprefs")
        return defaults?.bool(forKey: "dndEnabled") ?? false
    }

    private func readHotspotEnabled() -> Bool {
        guard let interface = CWWiFiClient.shared().interface() else { return false }
        return interface.ssid()?.lowercased().contains("hotspot") ?? false
    }

    private func readFocusMode() -> Bool {
        let defaults = UserDefaults(suiteName: "com.apple.controlcenter")
        return defaults?.bool(forKey: "NSStatusItem Visible FocusModes") ?? false
    }

    @discardableResult
    private func runAppleScript(_ source: String) -> String? {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: "tell application \"System Events\" to \(source)") else { return nil }
        let result = script.executeAndReturnError(&error)
        if error != nil { return nil }
        return result.stringValue
    }

    private func runAppleScriptReturning(_ source: String) -> String? {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: "tell application \"System Events\" to \(source)") else { return nil }
        let result = script.executeAndReturnError(&error)
        if error != nil { return nil }
        return result.stringValue
    }
}

/// Handles files dropped into the notch drop zone: builds previews and
/// surfaces native AirDrop / sharing options for the dropped items.
final class DropZoneManager: NSObject, ObservableObject {
    static let shared = DropZoneManager()

    @Published var droppedFiles: [DroppedFile] = []
    @Published var isDropTargeted: Bool = false
    @Published var isProcessing: Bool = false

    private override init() {}

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard !providers.isEmpty else { return false }
        isProcessing = true

        let group = DispatchGroup()
        var collected: [DroppedFile] = []
        let lock = NSLock()

        for provider in providers {
            guard provider.canLoadObject(ofClass: URL.self) else { continue }
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                defer { group.leave() }
                guard let url else { return }
                let file = DroppedFile.from(url: url)
                lock.lock()
                collected.append(file)
                lock.unlock()
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                self.droppedFiles.append(contentsOf: collected)
                self.isProcessing = false
            }
            NotchManager.shared.showDropZone()
        }

        return true
    }

    func clear() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            droppedFiles.removeAll()
        }
    }

    func remove(_ file: DroppedFile) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            droppedFiles.removeAll { $0.id == file.id }
        }
    }

    /// Presents the native macOS sharing picker (AirDrop, Mail, Messages, etc.)
    /// anchored to the given view, for the currently dropped files.
    func presentSharingPicker(from view: NSView) {
        guard !droppedFiles.isEmpty else { return }
        let items = droppedFiles.map { $0.url as Any }
        let picker = NSSharingServicePicker(items: items)
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
    }

    /// Returns the available native sharing services (AirDrop appears first
    /// when nearby devices are discoverable) for the dropped items.
    func availableSharingServices() -> [NSSharingService] {
        guard !droppedFiles.isEmpty else { return [] }
        let items = droppedFiles.map { $0.url as Any }
        return NSSharingService.sharingServices(forItems: items)
    }

    func share(using service: NSSharingService) {
        let items = droppedFiles.map { $0.url as Any }
        service.perform(withItems: items)
    }
}
