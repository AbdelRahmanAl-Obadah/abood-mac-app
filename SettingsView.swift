import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label("General", systemImage: "gearshape") }
            AppearanceSettingsView()
                .tabItem { Label("Appearance", systemImage: "paintbrush") }
            NotchSettingsView()
                .tabItem { Label("Notch", systemImage: "rectangle.bottomthird.inset.filled") }
            NowPlayingSettingsView()
                .tabItem { Label("Now Playing", systemImage: "music.note") }
            SystemMonitorSettingsView()
                .tabItem { Label("Monitor", systemImage: "cpu") }
            GesturesSettingsView()
                .tabItem { Label("Gestures", systemImage: "hand.draw") }
            LiveActivitiesSettingsView()
                .tabItem { Label("Activities", systemImage: "waveform") }
            AboutSettingsView()
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .frame(width: 480, height: 380)
    }
}

private struct SettingsForm<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        Form { content }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct GeneralSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        SettingsForm {
            Toggle("Launch at Login", isOn: $appState.launchAtLogin)
            Toggle("Start Minimized", isOn: $appState.startMinimized)
            Toggle("Automatically Check for Updates", isOn: $appState.autoUpdates)
        }
    }
}

struct AppearanceSettingsView: View {
    @EnvironmentObject var appState: AppState
    private let accentOptions = ["blue", "purple", "pink", "red", "orange", "yellow", "green", "teal", "indigo"]

    var body: some View {
        SettingsForm {
            Picker("Color Scheme", selection: $appState.colorSchemeRaw) {
                Text("System").tag("system")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            }
            .pickerStyle(.segmented)

            HStack {
                Text("Accent Color")
                Spacer()
                HStack(spacing: 8) {
                    ForEach(accentOptions, id: \.self) { name in
                        Circle()
                            .fill(colorFor(name))
                            .frame(width: 18, height: 18)
                            .overlay {
                                if appState.accentColorRaw == name {
                                    Circle().stroke(.primary, lineWidth: 2)
                                }
                            }
                            .onTapGesture { appState.accentColorRaw = name }
                    }
                }
            }

            VStack(alignment: .leading) {
                Text("Glass Intensity")
                Slider(value: $appState.glassIntensity, in: 0...1)
            }
        }
    }

    private func colorFor(_ name: String) -> Color {
        switch name {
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
}

struct NotchSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        SettingsForm {
            Toggle("Expand on Hover", isOn: $appState.expandOnHover)
            Toggle("Compact Mode", isOn: $appState.compactMode)

            VStack(alignment: .leading) {
                Text("Animation Speed")
                Slider(value: $appState.animationSpeed, in: 0.5...2.0)
            }

            Picker("Notch Size", selection: $appState.notchSizeRaw) {
                Text("Small").tag("small")
                Text("Medium").tag("medium")
                Text("Large").tag("large")
            }
            .pickerStyle(.segmented)
        }
    }
}

struct NowPlayingSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        SettingsForm {
            Toggle("Show Artwork", isOn: $appState.showArtwork)
            Toggle("Show Artist", isOn: $appState.showArtist)
            Toggle("Show Progress Bar", isOn: $appState.showProgress)
        }
    }
}

struct SystemMonitorSettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var systemMonitor: SystemMonitorManager

    var body: some View {
        SettingsForm {
            VStack(alignment: .leading) {
                Text("Refresh Interval: \(String(format: "%.1f", appState.refreshInterval))s")
                Slider(value: $appState.refreshInterval, in: 0.5...5.0, step: 0.5) { _ in
                    systemMonitor.restart()
                }
            }
            Toggle("Enable Temperature", isOn: $appState.enableTemperature)
            Toggle("Enable Network Stats", isOn: $appState.enableNetworkStats)
        }
    }
}

struct GesturesSettingsView: View {
    var body: some View {
        SettingsForm {
            LabeledContent("Swipe Right") { Text("Next Track").foregroundStyle(.secondary) }
            LabeledContent("Swipe Left") { Text("Previous Track").foregroundStyle(.secondary) }
            LabeledContent("Swipe Up") { Text("Play / Pause").foregroundStyle(.secondary) }
            LabeledContent("Swipe Down") { Text("Open Full Player").foregroundStyle(.secondary) }
            Text("Gesture actions are currently fixed to these defaults.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct LiveActivitiesSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        SettingsForm {
            Toggle("Volume", isOn: $appState.showVolume)
            Toggle("Brightness", isOn: $appState.showBrightness)
            Toggle("Battery", isOn: $appState.showBattery)
            Toggle("Focus Mode", isOn: $appState.showFocusMode)
            Toggle("VPN", isOn: $appState.showVPN)
            Toggle("Do Not Disturb", isOn: $appState.showDND)
            Toggle("Hotspot", isOn: $appState.showHotspot)
        }
    }
}

struct AboutSettingsView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 40))
                .foregroundStyle(.blue.gradient)
            Text("NotchFlow")
                .font(.title2.bold())
            Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Designed and built for MacBooks with a camera notch.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Text("© 2026 NotchFlow. All rights reserved.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
