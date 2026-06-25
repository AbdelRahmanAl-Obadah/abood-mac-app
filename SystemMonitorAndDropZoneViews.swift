import SwiftUI

// MARK: - System Monitor

struct SystemMonitorCompactView: View {
    @EnvironmentObject var systemMonitor: SystemMonitorManager
    @EnvironmentObject var notchManager: NotchManager

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                MetricChip(title: "CPU", value: systemMonitor.metrics.cpuUsage, color: colorFor(systemMonitor.metrics.cpuColor))
                MetricChip(title: "RAM", value: systemMonitor.metrics.memoryUsage, color: colorFor(systemMonitor.metrics.memoryColor))
            }
            Button {
                notchManager.showSystemMonitor()
            } label: {
                Text("Open Full Monitor")
                    .font(.system(size: 11, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
    }

    private func colorFor(_ name: String) -> Color {
        switch name {
        case "green": return .green
        case "yellow": return .yellow
        default: return .red
        }
    }
}

private struct MetricChip: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(Int(value * 100))%")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct SystemMonitorPanelView: View {
    @EnvironmentObject var systemMonitor: SystemMonitorManager
    @EnvironmentObject var notchManager: NotchManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("System Monitor")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Button { notchManager.collapse() } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 12) {
                MetricCard(title: "CPU", percentage: systemMonitor.metrics.cpuUsage,
                           history: systemMonitor.cpuHistory, color: .blue,
                           subtitle: appState.enableTemperature ? temperatureText : nil)
                MetricCard(title: "Memory", percentage: systemMonitor.metrics.memoryUsage,
                           history: systemMonitor.memoryHistory, color: .purple,
                           subtitle: String(format: "%.1f / %.1f GB", systemMonitor.metrics.memoryUsedGB, systemMonitor.metrics.memoryTotalGB))
            }

            if appState.enableNetworkStats {
                HStack(spacing: 12) {
                    NetworkCard(icon: "arrow.up", label: "Upload", speed: systemMonitor.metrics.networkUpload, color: .green)
                    NetworkCard(icon: "arrow.down", label: "Download", speed: systemMonitor.metrics.networkDownload, color: .cyan)
                }
            }

            HStack(spacing: 12) {
                NetworkCard(icon: "opticaldiscdrive", label: "Disk Read", speed: systemMonitor.metrics.diskRead, color: .orange)
                NetworkCard(icon: "opticaldiscdrive.fill", label: "Disk Write", speed: systemMonitor.metrics.diskWrite, color: .pink)
            }

            BatteryRow(metrics: systemMonitor.metrics)
        }
        .padding(18)
    }

    private var temperatureText: String {
        if let temp = systemMonitor.metrics.cpuTemperature {
            return String(format: "%.0f°C", temp)
        }
        return "N/A"
    }
}

private struct MetricCard: View {
    let title: String
    let percentage: Double
    let history: [Double]
    let color: Color
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.system(size: 12, weight: .semibold))
                Spacer()
                Text("\(Int(percentage * 100))%")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
            }
            Sparkline(values: history, color: color)
                .frame(height: 36)
            if let subtitle {
                Text(subtitle).font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        GeometryReader { geo in
            Path { path in
                guard values.count > 1 else { return }
                let stepX = geo.size.width / CGFloat(values.count - 1)
                for (index, value) in values.enumerated() {
                    let x = CGFloat(index) * stepX
                    let y = geo.size.height * (1 - CGFloat(min(max(value, 0), 1)))
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
        .animation(.easeOut(duration: 0.3), value: values)
    }
}

private struct NetworkCard: View {
    let icon: String
    let label: String
    let speed: Double
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.system(size: 12, weight: .bold))
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 9)).foregroundStyle(.secondary)
                Text(NetworkSpeed(upload: speed, download: speed).uploadFormatted)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct BatteryRow: View {
    let metrics: SystemMetrics

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: metrics.isCharging ? "battery.100.bolt" : "battery.100")
                .foregroundStyle(colorFor(metrics.batteryColor))
            Text("\(metrics.batteryPercentage)%")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
            Text(metrics.isOnBattery ? "On Battery" : "Power Adapter")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(10)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }

    private func colorFor(_ name: String) -> Color {
        switch name {
        case "green": return .green
        case "yellow": return .yellow
        default: return .red
        }
    }
}

// MARK: - Drop Zone

struct DropZoneView: View {
    @EnvironmentObject var dropZone: DropZoneManager

    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .frame(height: 64)
                .overlay {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.secondary)
                        Text(dropZone.isDropTargeted ? "Release to add files" : "Drop files here")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .scaleEffect(dropZone.isDropTargeted ? 1.04 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: dropZone.isDropTargeted)
        }
    }
}

struct DropZoneActiveView: View {
    @EnvironmentObject var dropZone: DropZoneManager
    @EnvironmentObject var notchManager: NotchManager

    private let columns = [GridItem(.adaptive(minimum: 64), spacing: 8)]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Dropped Files")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                if !dropZone.droppedFiles.isEmpty {
                    Button("Clear") { dropZone.clear() }
                        .buttonStyle(.plain)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Button { notchManager.collapse() } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if dropZone.droppedFiles.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray.and.arrow.down.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.secondary)
                    Text("Drag images, videos or PDFs here")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 90)
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(dropZone.droppedFiles) { file in
                            FilePreviewTile(file: file)
                        }
                    }
                }
                .frame(maxHeight: 140)

                ShareOptionsRow()
            }
        }
        .padding(16)
    }
}

private struct FilePreviewTile: View {
    let file: DroppedFile
    @EnvironmentObject var dropZone: DropZoneManager

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                if let preview = file.preview {
                    Image(nsImage: preview)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 64, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.white.opacity(0.08))
                        .frame(width: 64, height: 48)
                        .overlay(Image(systemName: file.type.icon))
                }
                Button {
                    dropZone.remove(file)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.white, .black.opacity(0.6))
                }
                .buttonStyle(.plain)
                .offset(x: 6, y: -6)
            }
            Text(file.name)
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 64)
        }
    }
}

private struct ShareOptionsRow: View {
    @EnvironmentObject var dropZone: DropZoneManager

    var body: some View {
        HStack(spacing: 10) {
            shareButton(icon: "iphone", label: "iPhone")
            shareButton(icon: "ipad", label: "iPad")
            shareButton(icon: "laptopcomputer", label: "Mac")
            Spacer()
            Button {
                if let view = NSApp.keyWindow?.contentView {
                    dropZone.presentSharingPicker(from: view)
                }
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.1), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private func shareButton(icon: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 14))
            Text(label).font(.system(size: 8))
        }
        .foregroundStyle(.secondary)
        .frame(width: 44)
        .onTapGesture {
            if let view = NSApp.keyWindow?.contentView {
                dropZone.presentSharingPicker(from: view)
            }
        }
    }
}
