import AppKit
import Combine

struct NowPlayingInfo: Equatable {
    var title: String
    var artist: String
    var album: String
    var duration: Double
    var currentTime: Double
    var isPlaying: Bool
    var artwork: NSImage?
    var artworkColors: ArtworkColors

    static let empty = NowPlayingInfo(
        title: "Not Playing",
        artist: "",
        album: "",
        duration: 0,
        currentTime: 0,
        isPlaying: false,
        artwork: nil,
        artworkColors: .default
    )

    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(currentTime / duration, 1.0)
    }

    static func == (lhs: NowPlayingInfo, rhs: NowPlayingInfo) -> Bool {
        lhs.title == rhs.title &&
        lhs.artist == rhs.artist &&
        lhs.isPlaying == rhs.isPlaying &&
        lhs.currentTime == rhs.currentTime
    }
}

struct ArtworkColors {
    var primary: NSColor
    var secondary: NSColor
    var background: NSColor

    static let `default` = ArtworkColors(
        primary: .white,
        secondary: .lightGray,
        background: .darkGray
    )
}

enum MediaCommand {
    case play, pause, togglePlayPause, nextTrack, previousTrack
}
