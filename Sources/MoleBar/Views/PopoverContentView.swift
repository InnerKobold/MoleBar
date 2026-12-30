import AppKit
import MoleBarCore
import SwiftUI

struct PopoverContentView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            if appState.isShowingSettings {
                SettingsView(appState: appState)
            } else {
                dashboardView
            }
        }
        .frame(width: 356)
        .onAppear {
            appState.handlePopoverAppear()
        }
        .onDisappear {
            appState.handlePopoverDisappear()
        }
    }

    private var dashboardView: some View {
        VStack(spacing: 12) {
            headerBar

            if appState.environment.binaryPath == nil && !appState.isRefreshing {
                missingBinaryBanner
            }

            if let errorMessage = appState.lastErrorMessage {
                errorBanner(errorMessage)
            }

            SystemHealthCardView(metrics: appState.metrics) {
                launchAndHideMenu(.status)
            }

            ToolGridView(
                tools: MoleTool.primaryTools,
                isDryRunActive: appState.isDryRunActiveByModifier,
                onLaunch: { tool in
                    launchAndHideMenu(tool)
                },
                onDryRunLaunch: { tool in
                    launchAndHideMenu(tool, forceDryRun: true)
                }
            )

            RecentHistorySectionView(
                sessions: appState.recentSessions,
                onOpenHistory: {
                    launchAndHideMenu(.history)
                }
            )

            Divider()

            UtilitiesSectionView(
                touchIDEnabled: appState.environment.touchIDEnabled,
                onLaunch: { tool in
                    launchAndHideMenu(tool)
                }
            )
        }
        .padding(14)
    }

    private func launchAndHideMenu(_ tool: MoleTool, forceDryRun: Bool? = nil) {
        guard appState.launch(tool, forceDryRun: forceDryRun) else { return }
        dismiss()
        DispatchQueue.main.async {
            if let keyWindow = NSApp.keyWindow, keyWindow.isVisible {
                keyWindow.close()
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            Image(nsImage: MenuBarIcon.templateImage)
                .renderingMode(.template)
                .foregroundStyle(.primary)
                .frame(width: 22, height: 22)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

            Text("Mole")
                .font(.system(size: 15, weight: .semibold))

            if let version = appState.environment.version {
                Text("v\(version)")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.07), in: Capsule())
            } else if appState.environment.binaryPath == nil && !appState.isRefreshing {
                Text("Not Found")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.14), in: Capsule())
            }

            Spacer()

            if appState.isDryRunActiveByModifier {
                Text("DRY RUN")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.14), in: Capsule())
            }

            Button {
                Task { await appState.refreshAll() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .rotationEffect(.degrees(appState.isRefreshing ? 360 : 0))
                    .animation(
                        appState.isRefreshing
                            ? .linear(duration: 0.9).repeatForever(autoreverses: false)
                            : .default,
                        value: appState.isRefreshing
                    )
            }
            .buttonStyle(HeaderIconButtonStyle())
            .help("Refresh status and history")

            Button {
                appState.isShowingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(HeaderIconButtonStyle())
            .help("Settings")

            Button {
                appState.quit()
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(HeaderIconButtonStyle())
            .help("Quit MoleBar")
        }
    }

    private var missingBinaryBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 13))

            Text("Mole (`mo`) wasn't found in standard paths.")
                .font(.system(size: 11.5))
                .foregroundStyle(.primary)

            Spacer()

            Button("Set Path") {
                appState.isShowingSettings = true
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
        }
        .padding(9)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
                .font(.system(size: 12))

            Text(message)
                .font(.system(size: 11))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Spacer()

            Button {
                appState.lastErrorMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct HeaderIconButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? .primary : .secondary)
            .frame(width: 24, height: 24)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
            )
            .onHover { hovering in
                isHovered = hovering
            }
    }
}
