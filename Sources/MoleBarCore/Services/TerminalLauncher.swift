import AppKit
import Foundation

public enum TerminalLauncherError: LocalizedError, Sendable {
    case binaryNotFound
    case failedToWriteScript(String)
    case failedToLaunch(String)

    public var errorDescription: String? {
        switch self {
        case .binaryNotFound:
            return "Mole binary (mo) could not be found."
        case .failedToWriteScript(let reason):
            return "Could not prepare launch script: \(reason)"
        case .failedToLaunch(let reason):
            return "Could not open terminal: \(reason)"
        }
    }
}

public struct TerminalLauncher: Sendable {
    public init() {}

    @MainActor
    public func launch(
        tool: MoleTool,
        binaryPath: String,
        dryRun: Bool,
        terminalApp: TerminalApp,
        keepTerminalOpen: Bool
    ) async throws {
        let arguments = tool.effectiveArguments(dryRun: dryRun)
        let shouldPause = keepTerminalOpen && tool.pausesOnExit
        let scriptContent = ShellCommandBuilder.buildScript(
            executablePath: binaryPath,
            arguments: arguments,
            title: tool.title,
            pauseOnExit: shouldPause
        )

        let scriptURL = try writeTemporaryScript(contents: scriptContent)
        let targetApp = terminalApp.isInstalled ? terminalApp : .terminal

        do {
            try await openScript(scriptURL, in: targetApp)
        } catch {
            if targetApp != .terminal {
                try await openScript(scriptURL, in: .terminal)
            } else {
                throw TerminalLauncherError.failedToLaunch(error.localizedDescription)
            }
        }
    }

    private func writeTemporaryScript(contents: String) throws -> URL {
        let fileManager = FileManager.default
        let cachesDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Library/Caches", isDirectory: true)
        let moleCacheDir = cachesDir.appendingPathComponent("MoleBar", isDirectory: true)

        do {
            try fileManager.createDirectory(at: moleCacheDir, withIntermediateDirectories: true)
        } catch {
            throw TerminalLauncherError.failedToWriteScript(error.localizedDescription)
        }

        cleanupStaleScripts(in: moleCacheDir)

        let scriptURL = moleCacheDir.appendingPathComponent("run-\(UUID().uuidString).command")
        do {
            try contents.write(to: scriptURL, atomically: true, encoding: .utf8)
            try fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)
        } catch {
            throw TerminalLauncherError.failedToWriteScript(error.localizedDescription)
        }

        return scriptURL
    }

    private func cleanupStaleScripts(in directory: URL) {
        let fileManager = FileManager.default
        guard let urls = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return
        }

        let cutoff = Date().addingTimeInterval(-3600)
        for url in urls where url.pathExtension == "command" {
            let values = try? url.resourceValues(forKeys: [.contentModificationDateKey])
            if let modified = values?.contentModificationDate, modified < cutoff {
                try? fileManager.removeItem(at: url)
            }
        }
    }

    @MainActor
    private func openScript(_ scriptURL: URL, in terminalApp: TerminalApp) async throws {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true

        let app: NSRunningApplication
        switch terminalApp {
        case .terminal, .iterm, .warp:
            app = try await NSWorkspace.shared.open(
                [scriptURL],
                withApplicationAt: terminalApp.bundleURL,
                configuration: config
            )
        case .ghostty, .kitty, .wezterm, .alacritty:
            config.arguments = ["-e", scriptURL.path]
            app = try await NSWorkspace.shared.openApplication(
                at: terminalApp.bundleURL,
                configuration: config
            )
        }
        app.activate()
    }
}
