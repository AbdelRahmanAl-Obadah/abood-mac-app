import AppKit
import SwiftUI

class NotchWindowController: NSWindowController {
    private var notchWindow: NotchWindow?
    private var trackingArea: NSTrackingArea?

    convenience init() {
        let window = NotchWindow()
        self.init(window: window)
        self.notchWindow = window
        setupWindow()
    }

    private func setupWindow() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let notchWidth: CGFloat = 300
        let notchHeight: CGFloat = 38

        let windowFrame = NSRect(
            x: (screenFrame.width - notchWidth) / 2,
            y: screenFrame.height - notchHeight,
            width: notchWidth,
            height: notchHeight
        )

        window?.setFrame(windowFrame, display: false)

        let hostingView = NSHostingView(rootView:
            NotchView()
                .environmentObject(AppState.shared)
                .environmentObject(MediaManager.shared)
                .environmentObject(SystemMonitorManager.shared)
                .environmentObject(NotchManager.shared)
                .environmentObject(LiveActivityManager.shared)
                .environmentObject(DropZoneManager.shared)
        )
        hostingView.frame = window?.contentView?.bounds ?? .zero
        hostingView.autoresizingMask = [.width, .height]
        window?.contentView?.addSubview(hostingView)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    @objc private func screenParametersChanged() {
        repositionWindow()
    }

    func repositionWindow() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let currentFrame = window?.frame ?? .zero
        let newFrame = NSRect(
            x: (screenFrame.width - currentFrame.width) / 2,
            y: screenFrame.height - currentFrame.height,
            width: currentFrame.width,
            height: currentFrame.height
        )
        window?.setFrame(newFrame, display: true, animate: false)
    }

    func resizeWindow(to size: CGSize, animated: Bool = true) {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let newFrame = NSRect(
            x: (screenFrame.width - size.width) / 2,
            y: screenFrame.height - size.height,
            width: size.width,
            height: size.height
        )
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window?.animator().setFrame(newFrame, display: true)
            }
        } else {
            window?.setFrame(newFrame, display: true)
        }
    }
}

class NotchWindow: NSWindow {
    override init(
        contentRect: NSRect,
        styleMask style: NSWindow.StyleMask,
        backing backingStoreType: NSWindow.BackingStoreType,
        defer flag: Bool
    ) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        configure()
    }

    private func configure() {
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        ignoresMouseEvents = false
        isMovable = false
        isReleasedWhenClosed = false
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
