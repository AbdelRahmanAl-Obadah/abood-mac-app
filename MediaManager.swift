import AppKit
import Combine
import MediaPlayer

class MediaManager: ObservableObject {
    static let shared = MediaManager()

    @Published var nowPlaying: NowPlayingInfo = .empty
    @Published var isActive: Bool = false

    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private init() {}

    func start() {
        fetchNowPlaying()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.fetchNowPlaying()
        }

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(mediaChanged),
            name: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil
        )
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(mediaChanged),
            name: NSNotification.Name("com.spotify.client.PlaybackStateChanged"),
            object: nil
        )
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func mediaChanged() {
        DispatchQueue.main.async { [weak self] in
            self?.fetchNowPlaying()
        }
    }

    private func fetchNowPlaying() {
        // Try Music app first
        if let info = fetchMusicInfo() {
            updateNowPlaying(info)
            return
        }

        // Try Spotify
        if let info = fetchSpotifyInfo() {
            updateNowPlaying(info)
            return
        }

        // Try generic media keys approach via NSWorkspace
        DispatchQueue.main.async { [weak self] in
            self?.nowPlaying = .empty
            self?.isActive = false
        }
    }

    private func fetchMusicInfo() -> NowPlayingInfo? {
        let script = """
        tell application "Music"
            if it is running then
                if player state is playing or player state is paused then
                    set t to name of current track
                    set ar to artist of current track
                    set al to album of current track
                    set dur to duration of current track
                    set pos to player position
                    set pl to player state is playing
                    return t & "|" & ar & "|" & al & "|" & dur & "|" & pos & "|" & pl
                end if
            end if
        end tell
        """

        guard let result = runAppleScript(script), !result.isEmpty else { return nil }
        let parts = result.components(separatedBy: "|")
        guard parts.count >= 6 else { return nil }

        let title = parts[0]
        let artist = parts[1]
        let album = parts[2]
        let duration = Double(parts[3]) ?? 0
        let currentTime = Double(parts[4]) ?? 0
        let isPlaying = parts[5].trimmingCharacters(in: .whitespaces) == "true"

        let artwork = fetchMusicArtwork()
        let colors = artwork.map { extractColors(from: $0) } ?? .default

        return NowPlayingInfo(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            currentTime: currentTime,
            isPlaying: isPlaying,
            artwork: artwork,
            artworkColors: colors
        )
    }

    private func fetchSpotifyInfo() -> NowPlayingInfo? {
        let script = """
        tell application "Spotify"
            if it is running then
                if player state is playing or player state is paused then
                    set t to name of current track
                    set ar to artist of current track
                    set al to album of current track
                    set dur to duration of current track
                    set pos to player position
                    set pl to player state is playing
                    return t & "|" & ar & "|" & al & "|" & (dur / 1000) & "|" & pos & "|" & pl
                end if
            end if
        end tell
        """

        guard let result = runAppleScript(script), !result.isEmpty else { return nil }
        let parts = result.components(separatedBy: "|")
        guard parts.count >= 6 else { return nil }

        let title = parts[0]
        let artist = parts[1]
        let album = parts[2]
        let duration = Double(parts[3]) ?? 0
        let currentTime = Double(parts[4]) ?? 0
        let isPlaying = parts[5].trimmingCharacters(in: .whitespaces) == "true"

        return NowPlayingInfo(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            currentTime: currentTime,
            isPlaying: isPlaying,
            artwork: nil,
            artworkColors: .default
        )
    }

    private func fetchMusicArtwork() -> NSImage? {
        let script = """
        tell application "Music"
            if it is running then
                try
                    set artData to raw data of artwork 1 of current track
                    return artData
                end try
            end if
        end tell
        """
        // Artwork extraction is complex via AppleScript; use workspace icon as fallback
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Music") {
            return NSWorkspace.shared.icon(forFile: appURL.path)
        }
        return nil
    }

    private func runAppleScript(_ script: String) -> String? {
        var error: NSDictionary?
        guard let appleScript = NSAppleScript(source: script) else { return nil }
        let result = appleScript.executeAndReturnError(&error)
        if error != nil { return nil }
        return result.stringValue
    }

    private func updateNowPlaying(_ info: NowPlayingInfo) {
        DispatchQueue.main.async { [weak self] in
            self?.nowPlaying = info
            self?.isActive = true
        }
    }

    func sendCommand(_ command: MediaCommand) {
        switch command {
        case .togglePlayPause:
            sendMediaKey(.play)
        case .play:
            sendMediaKey(.play)
        case .pause:
            sendMediaKey(.play)
        case .nextTrack:
            sendMediaKey(.fastForward)
        case .previousTrack:
            sendMediaKey(.rewind)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.fetchNowPlaying()
        }
    }

    private func sendMediaKey(_ key: NSEvent.SpecialKey) {
        let keyCode: Int
        switch key {
        case .play: keyCode = NX_KEYTYPE_PLAY
        case .fastForward: keyCode = NX_KEYTYPE_FAST
        case .rewind: keyCode = NX_KEYTYPE_REWIND
        default: return
        }

        func postEvent(type: Int) {
            let event = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: .init(rawValue: 0xa00),
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: (keyCode << 16) | (type << 8),
                data2: -1
            )
            event?.cgEvent?.post(tap: .cghidEventTap)
        }

        postEvent(type: 0x0A)
        postEvent(type: 0x0B)
    }

    private func extractColors(from image: NSImage) -> ArtworkColors {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return .default
        }

        let size = CGSize(width: 50, height: 50)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var pixelData = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(
            data: &pixelData,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return .default }

        context.interpolationQuality = .low
        context.draw(cgImage, in: CGRect(origin: .zero, size: size))

        let r = CGFloat(pixelData[0]) / 255.0
        let g = CGFloat(pixelData[1]) / 255.0
        let b = CGFloat(pixelData[2]) / 255.0

        let primary = NSColor(red: r, green: g, blue: b, alpha: 1.0)
        let secondary = NSColor(red: r * 0.8, green: g * 0.8, blue: b * 0.8, alpha: 1.0)
        let background = NSColor(red: r * 0.3, green: g * 0.3, blue: b * 0.3, alpha: 1.0)

        return ArtworkColors(primary: primary, secondary: secondary, background: background)
    }
}

private let NX_KEYTYPE_PLAY: Int = 16
private let NX_KEYTYPE_FAST: Int = 19
private let NX_KEYTYPE_REWIND: Int = 20
