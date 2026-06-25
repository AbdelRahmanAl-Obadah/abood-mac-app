import SwiftUI

enum LiveActivityType: String, CaseIterable, Identifiable {
    case volume
    case brightness
    case battery
    case focusMode
    case vpn
    case doNotDisturb
    case hotspot

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .volume: return "Volume"
        case .brightness: return "Brightness"
        case .battery: return "Battery"
        case .focusMode: return "Focus"
        case .vpn: return "VPN"
        case .doNotDisturb: return "Do Not Disturb"
        case .hotspot: return "Hotspot"
        }
    }

    var icon: String {
        switch self {
        case .volume: return "speaker.wave.2.fill"
        case .brightness: return "sun.max.fill"
        case .battery: return "battery.100"
        case .focusMode: return "moon.fill"
        case .vpn: return "lock.shield.fill"
        case .doNotDisturb: return "bell.slash.fill"
        case .hotspot: return "personalhotspot"
        }
    }

    var color: Color {
        switch self {
        case .volume: return .blue
        case .brightness: return .yellow
        case .battery: return .green
        case .focusMode: return .indigo
        case .vpn: return .purple
        case .doNotDisturb: return .orange
        case .hotspot: return .teal
        }
    }
}

struct LiveActivityState {
    var volume: Double = 0.5
    var brightness: Double = 0.7
    var battery: Double = 1.0
    var isCharging: Bool = false
    var isFocusModeOn: Bool = false
    var isVPNConnected: Bool = false
    var isDoNotDisturbOn: Bool = false
    var isHotspotOn: Bool = false

    func value(for type: LiveActivityType) -> Double? {
        switch type {
        case .volume: return volume
        case .brightness: return brightness
        case .battery: return battery
        default: return nil
        }
    }

    func isActive(for type: LiveActivityType) -> Bool {
        switch type {
        case .volume: return true
        case .brightness: return true
        case .battery: return true
        case .focusMode: return isFocusModeOn
        case .vpn: return isVPNConnected
        case .doNotDisturb: return isDoNotDisturbOn
        case .hotspot: return isHotspotOn
        }
    }
}
