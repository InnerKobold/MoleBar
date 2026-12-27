import Foundation

public enum TerminalApp: String, CaseIterable, Identifiable, Sendable {
    case terminal
    case iterm
    case ghostty
    case warp
    case kitty
    case wezterm
    case alacritty

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .terminal: return "Terminal"
        case .iterm: return "iTerm"
        case .ghostty: return "Ghostty"
        case .warp: return "Warp"
        case .kitty: return "kitty"
        case .wezterm: return "WezTerm"
        case .alacritty: return "Alacritty"
        }
    }

    public var bundlePath: String {
        switch self {
        case .terminal: return "/System/Applications/Utilities/Terminal.app"
        case .iterm: return "/Applications/iTerm.app"
        case .ghostty: return "/Applications/Ghostty.app"
        case .warp: return "/Applications/Warp.app"
        case .kitty: return "/Applications/kitty.app"
        case .wezterm: return "/Applications/WezTerm.app"
        case .alacritty: return "/Applications/Alacritty.app"
        }
    }

    public var bundleURL: URL {
        URL(fileURLWithPath: bundlePath)
    }

    public var isInstalled: Bool {
        FileManager.default.fileExists(atPath: bundlePath)
    }

    public static var installedApps: [TerminalApp] {
        let installed = allCases.filter(\.isInstalled)
        return installed.isEmpty ? [.terminal] : installed
    }
}
