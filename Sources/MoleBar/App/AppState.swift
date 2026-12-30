import AppKit
import Foundation
import MoleBarCore
import Observation
import ServiceManagement
import SwiftUI

public enum MenuBarDisplayMode: String, CaseIterable, Identifiable, Sendable {
    case iconOnly
    case diskFree
    case cpuAndMemory

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .iconOnly: return "Icon"
        case .diskFree: return "Disk"
        case .cpuAndMemory: return "CPU/RAM"
        }
    }
}

@MainActor
@Observable
public final class AppState {
    private enum DefaultsKey {
        static let menuBarDisplayMode = "MoleBar.menuBarDisplayMode"
        static let preferredTerminal = "MoleBar.preferredTerminal"
        static let keepTerminalOpen = "MoleBar.keepTerminalOpen"
        static let defaultDryRun = "MoleBar.defaultDryRun"
        static let customBinaryPath = "MoleBar.customBinaryPath"
    }

    // MARK: - Persisted Preferences

    public var menuBarDisplayMode: MenuBarDisplayMode {
        didSet {
            UserDefaults.standard.set(menuBarDisplayMode.rawValue, forKey: DefaultsKey.menuBarDisplayMode)
            updateMetricsTimerState()
        }
    }

    public var preferredTerminalRaw: String {
        didSet {
            UserDefaults.standard.set(preferredTerminalRaw, forKey: DefaultsKey.preferredTerminal)
        }
    }

    public var keepTerminalOpen: Bool {
        didSet {
            UserDefaults.standard.set(keepTerminalOpen, forKey: DefaultsKey.keepTerminalOpen)
        }
    }

    public var defaultDryRun: Bool {
        didSet {
            UserDefaults.standard.set(defaultDryRun, forKey: DefaultsKey.defaultDryRun)
        }
    }

    public var customBinaryPath: String {
        didSet {
            UserDefaults.standard.set(customBinaryPath, forKey: DefaultsKey.customBinaryPath)
        }
    }

    // MARK: - Live State

    public var environment: MoleEnvironmentInfo = .notFound
    public var metrics: SystemMetrics = .empty
    public var recentSessions: [MoleSession] = []
    public var isRefreshing: Bool = false
    public var isOptionKeyPressed: Bool = false
    public var isShowingSettings: Bool = false
    public var isPopoverOpen: Bool = false {
        didSet {
            updateMetricsTimerState()
        }
    }
    public var lastErrorMessage: String?
    public var launchAtLoginEnabled: Bool = false
    public var launchAtLoginStatusNote: String?

    private let moleService = MoleService()
    private let metricsProvider = SystemMetricsProvider()
    private let terminalLauncher = TerminalLauncher()
    private var metricsTimer: Timer?
    private var flagsMonitor: Any?

    public init() {
        let defaults = UserDefaults.standard
        if let rawMode = defaults.string(forKey: DefaultsKey.menuBarDisplayMode),
           let mode = MenuBarDisplayMode(rawValue: rawMode) {
            self.menuBarDisplayMode = mode
        } else {
            self.menuBarDisplayMode = .iconOnly
        }

        self.preferredTerminalRaw = defaults.string(forKey: DefaultsKey.preferredTerminal)
            ?? TerminalApp.terminal.rawValue

        if defaults.object(forKey: DefaultsKey.keepTerminalOpen) != nil {
            self.keepTerminalOpen = defaults.bool(forKey: DefaultsKey.keepTerminalOpen)
        } else {
            self.keepTerminalOpen = true
        }

        self.defaultDryRun = defaults.bool(forKey: DefaultsKey.defaultDryRun)
        self.customBinaryPath = defaults.string(forKey: DefaultsKey.customBinaryPath) ?? ""

        self.metrics = metricsProvider.sample()
        syncLaunchAtLoginState()
        updateMetricsTimerState()

        Task {
            await refreshAll()
        }
    }

    public var preferredTerminal: TerminalApp {
        get { TerminalApp(rawValue: preferredTerminalRaw) ?? .terminal }
        set { preferredTerminalRaw = newValue.rawValue }
    }

    public var isDryRunActiveByModifier: Bool {
        defaultDryRun != isOptionKeyPressed
    }

    public var menuBarText: String? {
        switch menuBarDisplayMode {
        case .iconOnly:
            return nil
        case .diskFree:
            return metrics.diskTotalBytes > 0 ? metrics.formattedDiskFree : nil
        case .cpuAndMemory:
            let cpu = metrics.cpuUsagePercent.map { "\(Int($0.rounded()))%" } ?? "--"
            let mem = metrics.memoryTotalBytes > 0 ? "\(metrics.memoryUsedPercent)%" : "--"
            return "\(cpu) · \(mem)"
        }
    }

    public var isRunningInAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    public func handlePopoverAppear() {
        isPopoverOpen = true
        isOptionKeyPressed = NSEvent.modifierFlags.contains(.option)
        startOptionKeyMonitor()
        Task {
            await refreshAll()
        }
    }

    public func handlePopoverDisappear() {
        isPopoverOpen = false
        isOptionKeyPressed = false
        stopOptionKeyMonitor()
    }

    public func refreshAll() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        metrics = metricsProvider.sample()
        let env = await moleService.fetchEnvironment(customPath: customBinaryPath)
        environment = env

        if let binaryPath = env.binaryPath {
            recentSessions = await moleService.fetchHistory(binaryPath: binaryPath)
        } else {
            recentSessions = []
        }

        // Sample again shortly if CPU delta wasn't ready yet so CPU % populates quickly.
        if metrics.cpuUsagePercent == nil {
            try? await Task.sleep(for: .milliseconds(350))
            metrics = metricsProvider.sample()
        }
    }

    @discardableResult
    public func launch(_ tool: MoleTool, forceDryRun: Bool? = nil) -> Bool {
        lastErrorMessage = nil

        guard let binaryPath = environment.binaryPath ?? MoleService.resolveBinaryPath(customPath: customBinaryPath) else {
            lastErrorMessage = TerminalLauncherError.binaryNotFound.localizedDescription
            return false
        }

        let effectiveDryRun = forceDryRun ?? (defaultDryRun != isOptionKeyPressed)
        let terminal = preferredTerminal
        let keepOpen = keepTerminalOpen

        Task {
            do {
                try await terminalLauncher.launch(
                    tool: tool,
                    binaryPath: binaryPath,
                    dryRun: effectiveDryRun,
                    terminalApp: terminal,
                    keepTerminalOpen: keepOpen
                )
            } catch {
                self.lastErrorMessage = error.localizedDescription
            }
        }
        return true
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginStatusNote = nil
        guard isRunningInAppBundle else {
            launchAtLoginEnabled = false
            launchAtLoginStatusNote = "Available when running from MoleBar.app."
            return
        }

        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginStatusNote = error.localizedDescription
        }
        syncLaunchAtLoginState()
    }

    public func autoDetectBinaryPath() {
        customBinaryPath = ""
        Task {
            await refreshAll()
        }
    }

    public func quit() {
        NSApp.terminate(nil)
    }

    private func syncLaunchAtLoginState() {
        guard isRunningInAppBundle else {
            launchAtLoginEnabled = false
            return
        }
        let status = SMAppService.mainApp.status
        launchAtLoginEnabled = (status == .enabled)
    }

    private func updateMetricsTimerState() {
        let shouldRunTimer = isPopoverOpen || menuBarDisplayMode != .iconOnly
        if shouldRunTimer {
            guard metricsTimer == nil else { return }
            let timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.metrics = self.metricsProvider.sample()
                }
            }
            timer.tolerance = 1.0
            metricsTimer = timer
        } else {
            metricsTimer?.invalidate()
            metricsTimer = nil
        }
    }

    private func startOptionKeyMonitor() {
        stopOptionKeyMonitor()
        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            let pressed = event.modifierFlags.contains(.option)
            Task { @MainActor [weak self] in
                self?.isOptionKeyPressed = pressed
            }
            return event
        }
    }

    private func stopOptionKeyMonitor() {
        if let monitor = flagsMonitor {
            NSEvent.removeMonitor(monitor)
            flagsMonitor = nil
        }
    }
}
