import SwiftUI
import AppKit

// MARK: - Main Notch View

struct NotchView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var mediaManager: MediaManager
    @EnvironmentObject var systemMonitor: SystemMonitorManager
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var liveActivity: LiveActivityManager
    @EnvironmentObject var dropZone: DropZoneManager

    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false

    var body: some View {
        ZStack(alignment: .top) {
            notchBody
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Notch Body

    private var notchBody: some View {
        ZStack {
            // Glass background
            RoundedRectangle(cornerRadius: notchManager.geometry.cornerRadius, style: .continuous)
                .fill(.black.opacity(0.85))
                .background(
                    RoundedRectangle(cornerRadius: notchManager.geometry.cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .opacity(appState.glassIntensity)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: notchManager.geometry.cornerRadius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.15), .white.opacity(0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                )

            // Content
            Group {
                switch notchManager.expansionState {
                case .collapsed:
                    CollapsedView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.95)),
                            removal: .opacity.combined(with: .scale(scale: 0.95))
                        ))

                case .expanded:
                    ExpandedView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity.combined(with: .scale(scale: 0.95))
                        ))

                case .fullPlayer:
                    FullPlayerView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity.combined(with: .move(edge: .top))
                        ))

                case .systemMonitor:
                    SystemMonitorPanelView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity
                        ))

                case .dropZone:
                    DropZoneActiveView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity
                        ))

                case .settings:
                    QuickSettingsView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity
                        ))
                }
            }
            .padding(.horizontal, notchManager.expansionState == .collapsed ? 12 : 16)
            .padding(.vertical, notchManager.expansionState == .collapsed ? 6 : 12)
        }
        .frame(
            width: notchManager.geometry.width,
            height: notchManager.geometry.height
        )
        .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 8)
        .shadow(color: appState.accentColor.opacity(0.1), radius: 30, x: 0, y: 0)
        .onHover { hovering in
            if hovering {
                notchManager.handleHoverEntered()
            } else {
                notchManager.handleHoverExited()
            }
        }
        .gesture(
            DragGesture(minimumDistance: 20)
                .onChanged { value in
                    dragOffset = value.translation
                    isDragging = true
                }
                .onEnded { value in
                    isDragging = false
                    dragOffset = .zero
                    notchManager.handleSwipeGesture(translation: value.translation)
                }
        )
        .onDrop(of: [.fileURL], isTargeted: $dropZone.isDropTargeted) { providers in
            if notchManager.expansionState == .collapsed || notchManager.expansionState == .expanded {
                notchManager.showDropZone()
            }
            return dropZone.handleDrop(providers: providers)
        }
        .animation(
            .spring(response: 0.4 / max(appState.animationSpeed, 0.1), dampingFraction: 0.75),
            value: notchManager.expansionState
        )
        .animation(
            .spring(response: 0.4 / max(appState.animationSpeed, 0.1), dampingFraction: 0.75),
            value: notchManager.geometry.width
        )
    }
}

// MARK: - Collapsed View

struct CollapsedView: View {
    @EnvironmentObject var mediaManager: MediaManager
    @EnvironmentObject var liveActivity: LiveActivityManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 10) {
            // Album artwork
            if appState.showArtwork, let artwork = mediaManager.nowPlaying.artwork {
                Image(nsImage: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 22, height: 22)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .transition(.scale.combined(with: .opacity))
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
            }

            // Track info (scrolling if playing)
            if mediaManager.isActive {
                VStack(alignment: .leading, spacing: 1) {
                    Text(mediaManager.nowPlaying.title)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if appState.showArtist {
                        Text(mediaManager.nowPlaying.artist)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 80, alignment: .leading)
            }

            Spacer()

            // Live indicators
            HStack(spacing: 6) {
                // Volume dot
                if appState.showVolume {
                    LiveDot(
                        icon: "speaker.wave.1.fill",
                        value: liveActivity.state.volume,
                        color: .blue,
                        isHighlighted: liveActivity.recentlyChanged == .volume
                    )
                }

                // Battery
                if appState.showBattery {
                    BatteryDot(
                        level: liveActivity.state.battery,
                        isCharging: liveActivity.state.isCharging
                    )
                }

                // Focus indicator
                if appState.showFocusMode && liveActivity.state.isFocusModeOn {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.indigo)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct LiveDot: View {
    let icon: String
    let value: Double
    let color: Color
    let isHighlighted: Bool

    var body: some View {
        ZStack {
            if isHighlighted {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 20, height: 20)
                    .transition(.scale.combined(with: .opacity))
            }
            Image(systemName: icon)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(isHighlighted ? color : .white.opacity(0.4))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHighlighted)
    }
}

private struct BatteryDot: View {
    let level: Double
    let isCharging: Bool

    var color: Color {
        if isCharging { return .green }
        if level > 0.5 { return .white.opacity(0.6) }
        if level > 0.2 { return .yellow }
        return .red
    }

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: isCharging ? "battery.100.bolt" : "battery.100")
                .font(.system(size: 10))
                .foregroundStyle(color)
            Text("\(Int(level * 100))%")
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(color)
        }
    }
}

// MARK: - Expanded View

struct ExpandedView: View {
    @EnvironmentObject var mediaManager: MediaManager
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var liveActivity: LiveActivityManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 12) {
            // Panel selector tabs
            PanelTabBar()

            // Content
            Group {
                switch notchManager.activePanel {
                case .nowPlaying:
                    NowPlayingView()
                case .systemMonitor:
                    SystemMonitorCompactView()
                case .quickActions:
                    QuickActionsView()
                case .liveActivities:
                    LiveActivitiesGridView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct PanelTabBar: View {
    @EnvironmentObject var notchManager: NotchManager

    private let panels: [(NotchManager.NotchPanel, String, String)] = [
        (.nowPlaying, "music.note", "Music"),
        (.liveActivities, "waveform", "Activity"),
        (.systemMonitor, "cpu", "Monitor"),
        (.quickActions, "bolt.fill", "Actions")
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(panels, id: \.0.hashValue) { panel, icon, label in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        notchManager.activePanel = panel
                    }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: icon)
                            .font(.system(size: 11, weight: .medium))
                        Text(label)
                            .font(.system(size: 8, weight: .medium))
                    }
                    .foregroundStyle(notchManager.activePanel == panel ? .white : .white.opacity(0.35))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(notchManager.activePanel == panel ? .white.opacity(0.12) : .clear)
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Button {
                notchManager.collapse()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Now Playing View

struct NowPlayingView: View {
    @EnvironmentObject var mediaManager: MediaManager
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 14) {
            // Artwork
            if appState.showArtwork {
                artworkView
            }

            // Track info + controls
            VStack(alignment: .leading, spacing: 8) {
                trackInfo
                if appState.showProgress {
                    progressBar
                }
                mediaControls
            }
        }
    }

    private var artworkView: some View {
        ZStack {
            if let artwork = mediaManager.nowPlaying.artwork {
                Image(nsImage: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(LinearGradient(
                        colors: [appState.accentColor.opacity(0.4), appState.accentColor.opacity(0.1)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 72, height: 72)
                    .overlay(
                        Image(systemName: "music.note")
                            .font(.system(size: 24))
                            .foregroundStyle(.white.opacity(0.5))
                    )
            }
        }
        .onTapGesture {
            notchManager.showFullPlayer()
        }
    }

    private var trackInfo: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(mediaManager.isActive ? mediaManager.nowPlaying.title : "Nothing Playing")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)

            if appState.showArtist {
                Text(mediaManager.isActive ? mediaManager.nowPlaying.artist : "Open Music or Spotify")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var progressBar: some View {
        VStack(spacing: 3) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.1))
                        .frame(height: 3)

                    Capsule()
                        .fill(LinearGradient(
                            colors: [appState.accentColor, appState.accentColor.opacity(0.7)],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(width: geo.size.width * mediaManager.nowPlaying.progress, height: 3)
                        .animation(.linear(duration: 1), value: mediaManager.nowPlaying.progress)
                }
            }
            .frame(height: 3)

            HStack {
                Text(formatTime(mediaManager.nowPlaying.currentTime))
                Spacer()
                Text(formatTime(mediaManager.nowPlaying.duration))
            }
            .font(.system(size: 8, weight: .medium, design: .rounded))
            .foregroundStyle(.white.opacity(0.35))
        }
    }

    private var mediaControls: some View {
        HStack(spacing: 16) {
            MediaButton(icon: "backward.fill", size: 13) {
                mediaManager.sendCommand(.previousTrack)
            }
            MediaButton(
                icon: mediaManager.nowPlaying.isPlaying ? "pause.fill" : "play.fill",
                size: 16
            ) {
                mediaManager.sendCommand(.togglePlayPause)
            }
            MediaButton(icon: "forward.fill", size: 13) {
                mediaManager.sendCommand(.nextTrack)
            }

            Spacer()

            // Volume quick control
            HStack(spacing: 6) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                Slider(value: Binding(
                    get: { LiveActivityManager.shared.state.volume },
                    set: { LiveActivityManager.shared.setVolume($0) }
                ), in: 0...1)
                .controlSize(.mini)
                .frame(width: 50)
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

private struct MediaButton: View {
    let icon: String
    let size: CGFloat
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(isPressed ? .white.opacity(0.15) : .white.opacity(0.07), in: Circle())
                .scaleEffect(isPressed ? 0.88 : 1.0)
        }
        .buttonStyle(.plain)
        .onLongPressGesture(minimumDuration: 0, maximumDistance: 50, pressing: { pressing in
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = pressing
            }
        }, perform: {})
    }
}

// MARK: - Full Player View

struct FullPlayerView: View {
    @EnvironmentObject var mediaManager: MediaManager
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var liveActivity: LiveActivityManager

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Now Playing")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button { notchManager.collapse() } label: {
                    Image(systemName: "chevron.up.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.3))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 16) {
                // Large artwork
                ZStack {
                    if let artwork = mediaManager.nowPlaying.artwork {
                        Image(nsImage: artwork)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 100, height: 100)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: appState.accentColor.opacity(0.3), radius: 16, x: 0, y: 8)
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(
                                colors: [appState.accentColor.opacity(0.5), appState.accentColor.opacity(0.15)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            ))
                            .frame(width: 100, height: 100)
                            .overlay(
                                Image(systemName: "music.note")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.white.opacity(0.4))
                            )
                    }
                }
                .scaleEffect(mediaManager.nowPlaying.isPlaying ? 1.0 : 0.92)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: mediaManager.nowPlaying.isPlaying)

                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(mediaManager.isActive ? mediaManager.nowPlaying.title : "Not Playing")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Text(mediaManager.isActive ? mediaManager.nowPlaying.artist : "—")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                        Text(mediaManager.nowPlaying.album)
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.3))
                    }

                    // Progress
                    VStack(spacing: 4) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.1)).frame(height: 3)
                                Capsule()
                                    .fill(LinearGradient(
                                        colors: [appState.accentColor, appState.accentColor.opacity(0.6)],
                                        startPoint: .leading, endPoint: .trailing
                                    ))
                                    .frame(width: geo.size.width * mediaManager.nowPlaying.progress, height: 3)
                                    .animation(.linear(duration: 1), value: mediaManager.nowPlaying.progress)
                            }
                        }
                        .frame(height: 3)

                        HStack {
                            Text(formatTime(mediaManager.nowPlaying.currentTime))
                            Spacer()
                            Text(formatTime(mediaManager.nowPlaying.duration))
                        }
                        .font(.system(size: 8, design: .rounded))
                        .foregroundStyle(.white.opacity(0.3))
                    }

                    // Controls
                    HStack(spacing: 14) {
                        MediaButton(icon: "backward.fill", size: 14) { mediaManager.sendCommand(.previousTrack) }
                        MediaButton(icon: mediaManager.nowPlaying.isPlaying ? "pause.fill" : "play.fill", size: 18) {
                            mediaManager.sendCommand(.togglePlayPause)
                        }
                        MediaButton(icon: "forward.fill", size: 14) { mediaManager.sendCommand(.nextTrack) }
                    }
                }
            }

            // Volume slider
            HStack(spacing: 8) {
                Image(systemName: "speaker.fill").font(.system(size: 10)).foregroundStyle(.secondary)
                Slider(value: Binding(
                    get: { liveActivity.state.volume },
                    set: { liveActivity.setVolume($0) }
                ), in: 0...1)
                .accentColor(appState.accentColor)
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
        .padding(2)
    }

    private func formatTime(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - Live Activities Grid

struct LiveActivitiesGridView: View {
    @EnvironmentObject var liveActivity: LiveActivityManager
    @EnvironmentObject var appState: AppState

    private var visibleActivities: [LiveActivityType] {
        LiveActivityType.allCases.filter { type in
            switch type {
            case .volume: return appState.showVolume
            case .brightness: return appState.showBrightness
            case .battery: return appState.showBattery
            case .focusMode: return appState.showFocusMode
            case .vpn: return appState.showVPN
            case .doNotDisturb: return appState.showDND
            case .hotspot: return appState.showHotspot
            }
        }
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(visibleActivities) { type in
                LiveActivityCard(type: type, state: liveActivity.state, isHighlighted: liveActivity.recentlyChanged == type)
            }
        }
    }
}

private struct LiveActivityCard: View {
    let type: LiveActivityType
    let state: LiveActivityState
    let isHighlighted: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(isHighlighted ? type.color.opacity(0.25) : .white.opacity(0.06))
                    .frame(width: 32, height: 32)

                Image(systemName: type.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isHighlighted ? type.color : (state.isActive(for: type) ? .white : .white.opacity(0.3)))
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHighlighted)

            if let value = state.value(for: type) {
                Text("\(Int(value * 100))%")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(isHighlighted ? type.color : .white.opacity(0.6))
            } else {
                Text(state.isActive(for: type) ? "On" : "Off")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(state.isActive(for: type) ? type.color : .white.opacity(0.3))
            }

            Text(type.displayName)
                .font(.system(size: 8))
                .foregroundStyle(.white.opacity(0.35))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isHighlighted ? type.color.opacity(0.1) : .white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(isHighlighted ? type.color.opacity(0.3) : .white.opacity(0.05), lineWidth: 0.5)
                )
        )
        .scaleEffect(isHighlighted ? 1.04 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHighlighted)
    }
}

// MARK: - Quick Actions

struct QuickActionsView: View {
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var liveActivity: LiveActivityManager

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                QuickActionButton(icon: "moon.fill", label: "Focus", color: .indigo, isActive: liveActivity.state.isFocusModeOn) {}
                QuickActionButton(icon: "bell.slash.fill", label: "DND", color: .orange, isActive: liveActivity.state.isDoNotDisturbOn) {}
                QuickActionButton(icon: "lock.shield.fill", label: "VPN", color: .purple, isActive: liveActivity.state.isVPNConnected) {}
                QuickActionButton(icon: "personalhotspot", label: "Hotspot", color: .teal, isActive: liveActivity.state.isHotspotOn) {}
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "speaker.wave.2.fill").font(.system(size: 10)).foregroundStyle(.blue)
                        Text("Volume").font(.system(size: 9)).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(liveActivity.state.volume * 100))%").font(.system(size: 9, design: .rounded)).foregroundStyle(.secondary)
                    }
                    Slider(value: Binding(
                        get: { liveActivity.state.volume },
                        set: { liveActivity.setVolume($0) }
                    ), in: 0...1).accentColor(.blue)
                }

                Divider().frame(height: 28)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "sun.max.fill").font(.system(size: 10)).foregroundStyle(.yellow)
                        Text("Brightness").font(.system(size: 9)).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(liveActivity.state.brightness * 100))%").font(.system(size: 9, design: .rounded)).foregroundStyle(.secondary)
                    }
                    Slider(value: Binding(
                        get: { liveActivity.state.brightness },
                        set: { liveActivity.setBrightness($0) }
                    ), in: 0...1).accentColor(.yellow)
                }
            }
        }
    }
}

private struct QuickActionButton: View {
    let icon: String
    let label: String
    let color: Color
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isActive ? color : .white.opacity(0.3))
                    .frame(width: 36, height: 30)
                    .background(isActive ? color.opacity(0.15) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                Text(label)
                    .font(.system(size: 8))
                    .foregroundStyle(isActive ? color : .white.opacity(0.3))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Quick Settings View

struct QuickSettingsView: View {
    @EnvironmentObject var notchManager: NotchManager

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quick Settings")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button { notchManager.collapse() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            Text("Open Settings from the menu bar icon.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(4)
    }
}
