import SwiftUI

enum NotchExpansionState {
    case collapsed
    case expanded
    case fullPlayer
    case systemMonitor
    case dropZone
    case settings
}

struct NotchGeometry {
    var width: CGFloat
    var height: CGFloat
    var cornerRadius: CGFloat

    static let collapsed = NotchGeometry(width: 200, height: 38, cornerRadius: 12)
    static let expanded = NotchGeometry(width: 460, height: 200, cornerRadius: 20)
    static let fullPlayer = NotchGeometry(width: 460, height: 320, cornerRadius: 20)
    static let systemMonitor = NotchGeometry(width: 560, height: 380, cornerRadius: 20)
    static let dropZone = NotchGeometry(width: 460, height: 280, cornerRadius: 20)
}

struct DroppedFile: Identifiable {
    var id = UUID()
    var url: URL
    var name: String
    var type: FileType
    var preview: NSImage?

    enum FileType {
        case image, video, pdf, other

        var icon: String {
            switch self {
            case .image: return "photo.fill"
            case .video: return "video.fill"
            case .pdf: return "doc.fill"
            case .other: return "doc.fill"
            }
        }
    }

    static func from(url: URL) -> DroppedFile {
        let ext = url.pathExtension.lowercased()
        let fileType: FileType

        if ["jpg", "jpeg", "png", "gif", "webp", "heic"].contains(ext) {
            fileType = .image
        } else if ["mp4", "mov", "avi", "m4v"].contains(ext) {
            fileType = .video
        } else if ext == "pdf" {
            fileType = .pdf
        } else {
            fileType = .other
        }

        var preview: NSImage?
        if fileType == .image {
            preview = NSImage(contentsOf: url)
        } else {
            preview = NSWorkspace.shared.icon(forFile: url.path)
        }

        return DroppedFile(url: url, name: url.lastPathComponent, type: fileType, preview: preview)
    }
}
