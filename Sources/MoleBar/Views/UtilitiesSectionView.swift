import MoleBarCore
import SwiftUI

struct UtilitiesSectionView: View {
    let touchIDEnabled: Bool
    let onLaunch: (MoleTool) -> Void

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 8) {
                UtilityActionButton(
                    title: "Open Mole Menu",
                    symbol: "terminal",
                    isProminent: true,
                    action: { onLaunch(.mainMenu) }
                )

                UtilityActionButton(
                    title: "External Drives",
                    symbol: "externaldrive",
                    isProminent: false,
                    action: { onLaunch(.analyzeVolumes) }
                )
            }

            HStack(spacing: 6) {
                Menu {
                    Button {
                        onLaunch(.cleanWhitelist)
                    } label: {
                        Label("Clean Whitelist", systemImage: "checklist")
                    }
                    Button {
                        onLaunch(.optimizeWhitelist)
                    } label: {
                        Label("Optimize Whitelist", systemImage: "slider.horizontal.3")
                    }
                    Button {
                        onLaunch(.purgePaths)
                    } label: {
                        Label("Purge Scan Paths", systemImage: "folder.badge.gearshape")
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 10.5))
                        Text("Whitelists & Paths")
                            .font(.system(size: 11, weight: .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity)
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .menuStyle(.borderlessButton)

                SmallUtilityChipButton(
                    title: "Touch ID",
                    symbol: "touchid",
                    statusColor: touchIDEnabled ? .green : .secondary,
                    action: { onLaunch(.touchID) }
                )

                SmallUtilityChipButton(
                    title: "Update",
                    symbol: "arrow.down.circle",
                    statusColor: nil,
                    action: { onLaunch(.update) }
                )
            }
        }
    }
}

private struct UtilityActionButton: View {
    let title: String
    let symbol: String
    let isProminent: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isProminent ? .white : .primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        isProminent
                            ? Color.accentColor.opacity(isHovered ? 0.9 : 1.0)
                            : Color.primary.opacity(isHovered ? 0.09 : 0.055)
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

private struct SmallUtilityChipButton: View {
    let title: String
    let symbol: String
    let statusColor: Color?
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                if let statusColor {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 5, height: 5)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(isHovered ? 0.09 : 0.05))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
