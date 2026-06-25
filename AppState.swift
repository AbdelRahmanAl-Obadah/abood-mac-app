import SwiftUI
import Combine

class AppState: ObservableObject {
    static let shared = AppState()

    // MARK: - General
    @AppStorage("launchAtLogin") var launchAtLogin: Bool = false
    @AppStorage("startMinimized") var startMinimized: Bool = false
    @AppStorage("autoUpdates") var autoUpdates: Bool = true

    // MARK: - Appearance
    @AppStorage("colorScheme") var colorSchemeRaw: String = "system"
    @AppStorage("accentColor") var accentColorRaw: String = "blue"
    @AppStorage("glassIntensity") var glassIntensity: Double = 0.8

    // MARK: - Notch
    @AppStorage("expandOnHover") var expandOnHover: Bool = true
    @AppStorage("animationSpeed") var animationSpeed: Double = 1.0
    @AppStorage("notchSize") var notchSizeRaw: String = "medium"
    @AppStorage("compactMode") var compactMode: Bool = false

    // MARK: - Now Playing
    @AppStorage("showArtwork") var showArtwork: Bool = true
    @AppStorage("showArtist") var showArtist: Bool = true
    @AppStorage("showProgress") var showProgress: Bool = true

    // MARK: - System Monitor
    @AppStorage("refreshInterval") var refreshInterval: Double = 2.0
    @AppStorage("enableTemperature") var enableTemperature: Bool = true
    @AppStorage("enableNetworkStats") var enableNetworkStats: Bool = true

    // MARK: - Live Activities
    @AppStorage("showVolume") var showVolume: Bool = true
    @AppStorage("showBrightness") var showBrightness: Bool = true
    @AppStorage("showBattery") var showBattery: Bool = true
    @AppStorage("showFocusMode") var showFocusMode: Bool = true
    @AppStorage("showVPN") var showVPN: Bool = true
    @AppStorage("showDND") var showDND: Bool = true
    @AppStorage("showHotspot") var showHotspot: Bool = false

    // MARK: - Computed Properties
    var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var accentColor: Color {
        switch accentColorRaw {
        case "purple": return .purple
        case "pink": return .pink
        case "red": return .red
        case "orange": return .orange
        case "yellow": return .yellow
        case "green": return .green
        case "teal": return .teal
        case "indigo": return .indigo
        default: return .blue
        }
    }

    var notchSize: NotchSize {
        NotchSize(rawValue: notchSizeRaw) ?? .medium
    }

    enum NotchSize: String, CaseIterable {
        case small, medium, large

        var expandedWidth: CGFloat {
            switch self {
            case .small: return 380
            case .medium: return 460
            case .large: return 560
            }
        }

        var expandedHeight: CGFloat {
            switch self {
            case .small: return 160
            case .medium: return 200
            case .large: return 240
            }
        }

        var collapsedWidth: CGFloat { 200 }
        var collapsedHeight: CGFloat { 38 }
    }
}
