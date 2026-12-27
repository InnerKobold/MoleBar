import MoleBarCore
import SwiftUI

struct SettingsView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    appState.isShowingSettings = false
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 12, weight: .medium))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)

                Spacer()

                Text("Settings")
                    .font(.system(size: 13, weight: .semibold))

                Spacer()

                // Balance spacing with Back button
                Color.clear.frame(width: 44, height: 1)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Toggle("Launch at Login", isOn: Binding(
                        get: { appState.launchAtLoginEnabled },
                        set: { appState.setLaunchAtLogin($0) }
                    ))
                    .font(.system(size: 12))
                    .disabled(!appState.isRunningInAppBundle)

                    if let note = appState.launchAtLoginStatusNote {
                        Text(note)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    } else if !appState.isRunningInAppBundle {
                        Text("Install MoleBar.app to enable Launch at Login.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Menu Bar Display")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)

                    Picker("Menu Bar Display", selection: $appState.menuBarDisplayMode) {
                        ForEach(MenuBarDisplayMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Terminal App")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)

                    Picker("Terminal App", selection: $appState.preferredTerminalRaw) {
                        ForEach(TerminalApp.installedApps) { app in
                            Text(app.displayName).tag(app.rawValue)
                        }
                    }
                    .labelsHidden()
                }

                Toggle("Keep Terminal Open After Command", isOn: $appState.keepTerminalOpen)
                    .font(.system(size: 12))

                Toggle("Default to Dry-Run Mode (--dry-run)", isOn: $appState.defaultDryRun)
                    .font(.system(size: 12))

                Divider()

                VStack(alignment: .leading, spacing: 5) {
                    Text("Mole Binary Path")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 6) {
                        TextField("/opt/homebrew/bin/mo", text: $appState.customBinaryPath)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11, design: .monospaced))
                            .onSubmit {
                                Task { await appState.refreshAll() }
                            }

                        Button("Auto-Detect") {
                            appState.autoDetectBinaryPath()
                        }
                        .controlSize(.small)
                    }

                    HStack(spacing: 6) {
                        if let path = appState.environment.binaryPath {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.green)
                            Text("\(path)\(appState.environment.version.map { " (v\($0))" } ?? "")")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        } else {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.orange)
                            Text("Mole binary not detected")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .padding(14)
    }
}
