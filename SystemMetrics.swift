import Foundation

struct SystemMetrics {
    var cpuUsage: Double
    var memoryUsage: Double
    var memoryUsedGB: Double
    var memoryTotalGB: Double
    var cpuTemperature: Double?
    var networkUpload: Double
    var networkDownload: Double
    var diskRead: Double
    var diskWrite: Double
    var batteryLevel: Double
    var isCharging: Bool
    var isOnBattery: Bool

    static let empty = SystemMetrics(
        cpuUsage: 0,
        memoryUsage: 0,
        memoryUsedGB: 0,
        memoryTotalGB: 8,
        cpuTemperature: nil,
        networkUpload: 0,
        networkDownload: 0,
        diskRead: 0,
        diskWrite: 0,
        batteryLevel: 1.0,
        isCharging: false,
        isOnBattery: true
    )

    var batteryPercentage: Int {
        Int(batteryLevel * 100)
    }

    var cpuColor: String {
        if cpuUsage < 0.5 { return "green" }
        if cpuUsage < 0.8 { return "yellow" }
        return "red"
    }

    var memoryColor: String {
        if memoryUsage < 0.6 { return "blue" }
        if memoryUsage < 0.85 { return "yellow" }
        return "red"
    }

    var batteryColor: String {
        if isCharging { return "green" }
        if batteryLevel > 0.5 { return "green" }
        if batteryLevel > 0.2 { return "yellow" }
        return "red"
    }
}

struct NetworkSpeed {
    var upload: Double
    var download: Double

    var uploadFormatted: String { formatSpeed(upload) }
    var downloadFormatted: String { formatSpeed(download) }

    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec < 1024 { return "\(Int(bytesPerSec)) B/s" }
        if bytesPerSec < 1024 * 1024 { return String(format: "%.1f KB/s", bytesPerSec / 1024) }
        return String(format: "%.1f MB/s", bytesPerSec / (1024 * 1024))
    }
}
