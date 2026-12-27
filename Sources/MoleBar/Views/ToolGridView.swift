import MoleBarCore
import SwiftUI

struct ToolGridView: View {
    let tools: [MoleTool]
    let isDryRunActive: Bool
    let onLaunch: (MoleTool) -> Void
    let onDryRunLaunch: (MoleTool) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Tools")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("⌥ Option for Dry Run")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(tools) { tool in
                    ToolCardView(
                        tool: tool,
                        isDryRunActive: isDryRunActive && tool.supportsDryRun,
                        onLaunch: { onLaunch(tool) },
                        onDryRunLaunch: { onDryRunLaunch(tool) }
                    )
                }
            }
        }
    }
}

private struct ToolCardView: View {
    let tool: MoleTool
    let isDryRunActive: Bool
    let onLaunch: () -> Void
    let onDryRunLaunch: () -> Void

    @State private var isHovered = false
    @State private var isPreviewHovered = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onLaunch) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: tool.symbolName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(tool.accentColor)
                            .frame(width: 24, height: 24)
                            .background(tool.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

                        Spacer(minLength: 20)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text(tool.title)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        Text(tool.subtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.primary.opacity(isHovered ? 0.08 : 0.045))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(
                            isDryRunActive
                                ? Color.orange.opacity(0.5)
                                : Color.primary.opacity(isHovered ? 0.14 : 0.07),
                            lineWidth: 1
                        )
                )
            }
            .buttonStyle(.plain)

            if tool.supportsDryRun {
                if isDryRunActive {
                    Text("DRY RUN")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.16), in: Capsule())
                        .padding(7)
                        .allowsHitTesting(false)
                } else {
                    Button(action: onDryRunLaunch) {
                        Image(systemName: "eye")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(isPreviewHovered ? .orange : .secondary)
                            .frame(width: 20, height: 20)
                            .background(
                                Circle()
                                    .fill(isPreviewHovered ? Color.orange.opacity(0.14) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(6)
                    .opacity(isHovered || isPreviewHovered ? 1 : 0.55)
                    .onHover { hovering in
                        isPreviewHovered = hovering
                    }
                    .help("Preview \(tool.title) with --dry-run")
                }
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

extension MoleTool {
    var accentColor: Color {
        switch accent {
        case .blue: return .blue
        case .red: return .red
        case .orange: return .orange
        case .purple: return .purple
        case .teal: return .teal
        case .indigo: return .indigo
        case .mint: return .mint
        case .green: return .green
        case .gray: return .secondary
        }
    }
}
