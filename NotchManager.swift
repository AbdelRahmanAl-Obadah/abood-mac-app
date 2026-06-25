import SwiftUI
import Combine

class NotchManager: ObservableObject {
    static let shared = NotchManager()

    @Published var expansionState: NotchExpansionState = .collapsed
    @Published var isHovered: Bool = false
    @Published var activePanel: NotchPanel = .nowPlaying
    @Published var geometry: NotchGeometry = .collapsed
    @Published var showDropZoneOverlay: Bool = false

    private var hoverTimer: Timer?
    private var collapseTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    enum NotchPanel {
        case nowPlaying
        case systemMonitor
        case quickActions
        case liveActivities
    }

    private init() {
        setupBindings()
    }

    private func setupBindings() {
        $expansionState
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.updateGeometry(for: state)
            }
            .store(in: &cancellables)
    }

    private func updateGeometry(for state: NotchExpansionState) {
        let appState = AppState.shared
        let size = appState.notchSize

        withAnimation(.spring(response: 0.4 / appState.animationSpeed, dampingFraction: 0.75)) {
            switch state {
            case .collapsed:
                geometry = .collapsed
            case .expanded:
                geometry = NotchGeometry(
                    width: size.expandedWidth,
                    height: size.expandedHeight,
                    cornerRadius: 20
                )
            case .fullPlayer:
                geometry = .fullPlayer
            case .systemMonitor:
                geometry = .systemMonitor
            case .dropZone:
                geometry = .dropZone
            case .settings:
                geometry = NotchGeometry(width: 460, height: 260, cornerRadius: 20)
            }
        }
    }

    func handleHoverEntered() {
        guard AppState.shared.expandOnHover else { return }
        hoverTimer?.invalidate()
        collapseTimer?.invalidate()

        hoverTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { [weak self] _ in
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                self?.isHovered = true
                if self?.expansionState == .collapsed {
                    self?.expansionState = .expanded
                }
            }
        }
    }

    func handleHoverExited() {
        hoverTimer?.invalidate()
        collapseTimer?.invalidate()

        collapseTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            guard let self else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                self.isHovered = false
                if self.expansionState == .expanded {
                    self.expansionState = .collapsed
                }
            }
        }
    }

    func expand() {
        collapseTimer?.invalidate()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            expansionState = .expanded
        }
    }

    func collapse() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            expansionState = .collapsed
            isHovered = false
        }
    }

    func showFullPlayer() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            expansionState = .fullPlayer
        }
    }

    func showSystemMonitor() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            expansionState = .systemMonitor
        }
    }

    func showDropZone() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            expansionState = .dropZone
        }
    }

    func handleSwipeGesture(translation: CGSize) {
        let threshold: CGFloat = 50

        if abs(translation.width) > abs(translation.height) {
            // Horizontal swipe
            if translation.width > threshold {
                MediaManager.shared.sendCommand(.nextTrack)
                triggerHaptic()
            } else if translation.width < -threshold {
                MediaManager.shared.sendCommand(.previousTrack)
                triggerHaptic()
            }
        } else {
            // Vertical swipe
            if translation.height < -threshold {
                MediaManager.shared.sendCommand(.togglePlayPause)
                triggerHaptic()
            } else if translation.height > threshold {
                showFullPlayer()
            }
        }
    }

    private func triggerHaptic() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }
}
