import Foundation

public enum ShellCommandBuilder {
    /// Escapes a value for safe POSIX single-quoted shell interpolation.
    public static func shellEscape(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "'", with: "'\\''")
        return "'\(escaped)'"
    }

    /// Builds a self-cleaning zsh `.command` script that runs Mole with a clean environment.
    public static func buildScript(
        executablePath: String,
        arguments: [String],
        title: String,
        pauseOnExit: Bool
    ) -> String {
        let escapedExec = shellEscape(executablePath)
        let escapedArgs = arguments.map(shellEscape)
        let invocation = ([escapedExec] + escapedArgs).joined(separator: " ")

        let displayCommand = (["mo"] + arguments).joined(separator: " ")
        let escapedDisplay = shellEscape("\(title) — \(displayCommand)")

        var lines: [String] = [
            "#!/bin/zsh",
            "trap 'rm -f \"$0\"' EXIT",
            "export PATH=\"/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH\"",
            "cd \"$HOME\" || true",
            "clear",
            "printf '\\033[2mMoleBar: %s\\033[0m\\n\\n' \(escapedDisplay)",
            invocation,
            "status_code=$?"
        ]

        if pauseOnExit {
            lines.append("printf '\\n'")
            lines.append("if [ $status_code -eq 0 ]; then")
            lines.append("  printf '\\033[32mDone.\\033[0m\\n'")
            lines.append("else")
            lines.append("  printf '\\033[33mExited with code %d.\\033[0m\\n' \"$status_code\"")
            lines.append("fi")
            lines.append("printf 'Press any key to close...'")
            lines.append("read -rk 1")
        }

        lines.append("exit $status_code")
        return lines.joined(separator: "\n") + "\n"
    }
}
