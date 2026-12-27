import Foundation

public struct MoleEnvironmentInfo: Sendable, Equatable {
    public let binaryPath: String?
    public let version: String?
    public let touchIDEnabled: Bool

    public init(binaryPath: String? = nil, version: String? = nil, touchIDEnabled: Bool = false) {
        self.binaryPath = binaryPath
        self.version = version
        self.touchIDEnabled = touchIDEnabled
    }

    public static let notFound = MoleEnvironmentInfo()
}

public enum MoleVersionParser {
    public static func parse(_ output: String) -> String? {
        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.lowercased().hasPrefix("mole version ") {
                let version = line.dropFirst("Mole version ".count).trimmingCharacters(in: .whitespacesAndNewlines)
                if !version.isEmpty {
                    return version
                }
            }
        }
        return nil
    }
}

public struct MoleService: Sendable {
    public init() {}

    public static func candidateBinaryPaths() -> [String] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            "/opt/homebrew/bin/mo",
            "/usr/local/bin/mo",
            "\(home)/.local/bin/mo",
            "/opt/homebrew/bin/mole",
            "/usr/local/bin/mole"
        ]
    }

    public static func resolveBinaryPath(customPath: String = "") -> String? {
        let trimmed = customPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            let expanded = (trimmed as NSString).expandingTildeInPath
            if FileManager.default.isExecutableFile(atPath: expanded) {
                return expanded
            }
        }

        for candidate in candidateBinaryPaths() {
            if FileManager.default.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }

    public func fetchEnvironment(customPath: String = "") async -> MoleEnvironmentInfo {
        guard let binaryPath = Self.resolveBinaryPath(customPath: customPath) else {
            return .notFound
        }

        async let versionOutput = runCommand(executablePath: binaryPath, arguments: ["--version"])
        async let touchIDStatus = detectTouchIDStatus(binaryPath: binaryPath)

        let version = MoleVersionParser.parse((await versionOutput) ?? "")
        let touchID = await touchIDStatus

        return MoleEnvironmentInfo(
            binaryPath: binaryPath,
            version: version,
            touchIDEnabled: touchID
        )
    }

    public func fetchHistory(binaryPath: String) async -> [MoleSession] {
        guard let output = await runCommand(executablePath: binaryPath, arguments: ["history", "--json"]),
              let data = output.data(using: .utf8)
        else {
            return []
        }

        do {
            let parsed = try MoleHistoryParser.parse(data)
            return parsed.sessions
        } catch {
            return []
        }
    }

    private func detectTouchIDStatus(binaryPath: String) async -> Bool {
        if let output = await runCommand(executablePath: binaryPath, arguments: ["touchid", "status"]) {
            let lowered = output.lowercased()
            if lowered.contains("not configured") || lowered.contains("disabled") {
                return false
            }
            if lowered.contains("configured") || lowered.contains("enabled") {
                return true
            }
        }

        for pamPath in ["/etc/pam.d/sudo_local", "/etc/pam.d/sudo"] {
            if let contents = try? String(contentsOfFile: pamPath, encoding: .utf8) {
                for rawLine in contents.split(whereSeparator: \.isNewline) {
                    let line = rawLine.trimmingCharacters(in: .whitespaces)
                    if !line.hasPrefix("#") && line.contains("pam_tid.so") {
                        return true
                    }
                }
            }
        }
        return false
    }

    private func runCommand(executablePath: String, arguments: [String]) async -> String? {
        await Task.detached(priority: .utility) {
            Self.executeProcessSync(executablePath: executablePath, arguments: arguments)
        }.value
    }

    private static func executeProcessSync(executablePath: String, arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser

        var env = ProcessInfo.processInfo.environment
        let existingPath = env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:\(existingPath)"
        env["NO_COLOR"] = "1"
        process.environment = env

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
        } catch {
            return nil
        }

        // Drain stdout and stderr concurrently before waitUntilExit() to avoid pipe buffer deadlocks.
        let group = DispatchGroup()
        nonisolated(unsafe) var stdoutData = Data()

        group.enter()
        DispatchQueue.global(qos: .utility).async {
            stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }

        group.enter()
        DispatchQueue.global(qos: .utility).async {
            _ = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }

        group.wait()
        process.waitUntilExit()

        return String(data: stdoutData, encoding: .utf8)
    }
}
