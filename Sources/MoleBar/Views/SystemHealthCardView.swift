import MoleBarCore
import SwiftUI

struct SystemHealthCardView: View {
    let metrics: SystemMetrics
    let onOpenStatus: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onOpenStatus) {
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    metricColumn(
                        icon: "internaldrive",
                        label: "Disk Free",
                        value: metrics.formattedDiskFree,
                        accent: .blue
                    )

                    divider

                    metricColumn(
                        icon: "memorychip",
                        label: "Memory",
                        value: "\(metrics.formattedMemoryUsed) / \(metrics.formattedMemoryTotal)",
                        accent: .purple
                    )

                    divider

                    metricColumn(
                        icon: "cpu",
                        label: "CPU",
                        value: metrics.formattedCPU,
                        accent: .green
                    )
                }

                if metrics.diskTotalBytes > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(diskBarColor)
                                .frame(width: max(4, geo.size.width * metrics.diskUsedFraction))
                        }
                    }
                    .frame(height: 4)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(isHovered ? 0.08 : 0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(isHovered ? 0.14 : 0.07), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .help("Open live Mole system monitor (mo status)")
    }

    private var diskBarColor: Color {
        if metrics.diskUsedFraction > 0.90 {
            return .red
        } else if metrics.diskUsedFraction > 0.78 {
            return .orange
        }
        return .blue
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.1))
            .frame(width: 1, height: 24)
    }

    private func metricColumn(icon: String, label: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
