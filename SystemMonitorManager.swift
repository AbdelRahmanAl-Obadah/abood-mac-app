import Foundation
import AppKit
import IOKit.ps
import Combine

class SystemMonitorManager: ObservableObject {
    static let shared = SystemMonitorManager()

    @Published var metrics: SystemMetrics = .empty
    @Published var cpuHistory: [Double] = Array(repeating: 0, count: 30)
    @Published var memoryHistory: [Double] = Array(repeating: 0, count: 30)

    private var timer: Timer?
    private var prevCPUInfo: processor_info_array_t?
    private var prevCPUInfoCount: mach_msg_type_number_t = 0
    private var prevNetworkStats: (bytesIn: Int64, bytesOut: Int64, time: Date)?

    private init() {}

    func start() {
        updateMetrics()
        let interval = AppState.shared.refreshInterval
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.updateMetrics()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func restart() {
        stop()
        start()
    }

    private func updateMetrics() {
        let cpu = getCPUUsage()
        let memory = getMemoryUsage()
        let battery = getBatteryInfo()
        let network = getNetworkSpeed()
        let disk = getDiskStats()

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.metrics = SystemMetrics(
                cpuUsage: cpu,
                memoryUsage: memory.usage,
                memoryUsedGB: memory.usedGB,
                memoryTotalGB: memory.totalGB,
                cpuTemperature: self.getCPUTemperature(),
                networkUpload: network.upload,
                networkDownload: network.download,
                diskRead: disk.read,
                diskWrite: disk.write,
                batteryLevel: battery.level,
                isCharging: battery.isCharging,
                isOnBattery: battery.isOnBattery
            )

            self.cpuHistory.append(cpu)
            if self.cpuHistory.count > 30 { self.cpuHistory.removeFirst() }

            self.memoryHistory.append(memory.usage)
            if self.memoryHistory.count > 30 { self.memoryHistory.removeFirst() }
        }
    }

    private func getCPUUsage() -> Double {
        var numCPUs: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var numCPUInfo: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )

        guard result == KERN_SUCCESS, let cpuInfo else { return 0 }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo), vm_size_t(numCPUInfo * UInt32(MemoryLayout<Int32>.size)))
        }

        var totalUsage: Double = 0
        for i in 0..<Int(numCPUs) {
            let base = Int(CPU_STATE_MAX) * i
            let user = Double(cpuInfo[base + Int(CPU_STATE_USER)])
            let system = Double(cpuInfo[base + Int(CPU_STATE_SYSTEM)])
            let nice = Double(cpuInfo[base + Int(CPU_STATE_NICE)])
            let idle = Double(cpuInfo[base + Int(CPU_STATE_IDLE)])
            let total = user + system + nice + idle
            let used = user + system + nice
            totalUsage += total > 0 ? used / total : 0
        }

        return totalUsage / Double(numCPUs)
    }

    private func getMemoryUsage() -> (usage: Double, usedGB: Double, totalGB: Double) {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)

        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, reboundPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else { return (0, 0, 8) }

        let pageSize = vm_kernel_page_size
        let totalRAM = Double(ProcessInfo.processInfo.physicalMemory)
        let usedPages = Double(stats.active_count + stats.wire_count + stats.compressor_page_count)
        let usedRAM = usedPages * Double(pageSize)

        let totalGB = totalRAM / (1024 * 1024 * 1024)
        let usedGB = usedRAM / (1024 * 1024 * 1024)
        let usage = usedRAM / totalRAM

        return (usage, usedGB, totalGB)
    }

    private func getBatteryInfo() -> (level: Double, isCharging: Bool, isOnBattery: Bool) {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]

        for source in sources {
            if let info = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any] {
                let capacity = info[kIOPSCurrentCapacityKey as String] as? Int ?? 0
                let maxCapacity = info[kIOPSMaxCapacityKey as String] as? Int ?? 100
                let isCharging = info[kIOPSIsChargingKey as String] as? Bool ?? false
                let powerSource = info[kIOPSPowerSourceStateKey as String] as? String ?? ""
                let isOnBattery = powerSource == kIOPSBatteryPowerValue

                let level = maxCapacity > 0 ? Double(capacity) / Double(maxCapacity) : 1.0
                return (level, isCharging, isOnBattery)
            }
        }
        return (1.0, false, false)
    }

    private func getNetworkSpeed() -> (upload: Double, download: Double) {
        var ifaddrs: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrs) == 0 else { return (0, 0) }
        defer { freeifaddrs(ifaddrs) }

        var totalBytesIn: Int64 = 0
        var totalBytesOut: Int64 = 0

        var ptr = ifaddrs
        while let current = ptr {
            let flags = current.pointee.ifa_flags
            if flags & UInt32(IFF_LOOPBACK) == 0,
               flags & UInt32(IFF_UP) != 0,
               current.pointee.ifa_addr?.pointee.sa_family == UInt8(AF_LINK) {
                let networkData = unsafeBitCast(current.pointee.ifa_data, to: UnsafeMutablePointer<if_data>.self)
                totalBytesIn += Int64(networkData.pointee.ifi_ibytes)
                totalBytesOut += Int64(networkData.pointee.ifi_obytes)
            }
            ptr = current.pointee.ifa_next
        }

        let now = Date()
        var upload: Double = 0
        var download: Double = 0

        if let prev = prevNetworkStats {
            let elapsed = now.timeIntervalSince(prev.time)
            if elapsed > 0 {
                upload = Double(totalBytesOut - prev.bytesOut) / elapsed
                download = Double(totalBytesIn - prev.bytesIn) / elapsed
            }
        }

        prevNetworkStats = (totalBytesIn, totalBytesOut, now)
        return (max(0, upload), max(0, download))
    }

    private func getDiskStats() -> (read: Double, write: Double) {
        return (0, 0) // Simplified for sandbox compatibility
    }

    private func getCPUTemperature() -> Double? {
        // Temperature requires SMC access which isn't available in sandboxed apps
        // Return nil to indicate not available
        return nil
    }
}
