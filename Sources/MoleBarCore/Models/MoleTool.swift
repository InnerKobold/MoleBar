import Foundation

public enum MoleToolAccent: String, Sendable, Equatable {
    case blue
    case red
    case orange
    case purple
    case teal
    case indigo
    case mint
    case green
    case gray
}

public enum MoleToolCategory: String, Sendable, Equatable {
    case primary
    case utility
}

public struct MoleTool: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let symbolName: String
    public let arguments: [String]
    public let supportsDryRun: Bool
    public let accent: MoleToolAccent
    public let pausesOnExit: Bool
    public let category: MoleToolCategory

    public init(
        id: String,
        title: String,
        subtitle: String,
        symbolName: String,
        arguments: [String],
        supportsDryRun: Bool,
        accent: MoleToolAccent,
        pausesOnExit: Bool,
        category: MoleToolCategory
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.symbolName = symbolName
        self.arguments = arguments
        self.supportsDryRun = supportsDryRun
        self.accent = accent
        self.pausesOnExit = pausesOnExit
        self.category = category
    }

    /// Returns the CLI arguments to pass to `mo`, appending `--dry-run` only when
    /// requested and supported by this tool.
    public func effectiveArguments(dryRun: Bool) -> [String] {
        guard dryRun && supportsDryRun else {
            return arguments
        }
        return arguments + ["--dry-run"]
    }

    public static let clean = MoleTool(
        id: "clean",
        title: "Clean",
        subtitle: "Free up disk space",
        symbolName: "sparkles",
        arguments: ["clean"],
        supportsDryRun: true,
        accent: .blue,
        pausesOnExit: true,
        category: .primary
    )

    public static let uninstall = MoleTool(
        id: "uninstall",
        title: "Uninstall",
        subtitle: "Remove apps & leftovers",
        symbolName: "trash",
        arguments: ["uninstall"],
        supportsDryRun: true,
        accent: .red,
        pausesOnExit: true,
        category: .primary
    )

    public static let optimize = MoleTool(
        id: "optimize",
        title: "Optimize",
        subtitle: "Refresh caches & services",
        symbolName: "bolt.fill",
        arguments: ["optimize"],
        supportsDryRun: true,
        accent: .orange,
        pausesOnExit: true,
        category: .primary
    )

    public static let analyze = MoleTool(
        id: "analyze",
        title: "Analyze",
        subtitle: "Explore disk usage",
        symbolName: "chart.pie.fill",
        arguments: ["analyze"],
        supportsDryRun: false,
        accent: .purple,
        pausesOnExit: false,
        category: .primary
    )

    public static let purge = MoleTool(
        id: "purge",
        title: "Purge",
        subtitle: "Clean project artifacts",
        symbolName: "folder.badge.minus",
        arguments: ["purge"],
        supportsDryRun: true,
        accent: .teal,
        pausesOnExit: true,
        category: .primary
    )

    public static let installer = MoleTool(
        id: "installer",
        title: "Installers",
        subtitle: "Remove .dmg & .pkg files",
        symbolName: "shippingbox",
        arguments: ["installer"],
        supportsDryRun: true,
        accent: .indigo,
        pausesOnExit: true,
        category: .primary
    )

    public static let slim = MoleTool(
        id: "slim",
        title: "Slim Apps",
        subtitle: "Strip Intel app code",
        symbolName: "scalemass",
        arguments: ["slim"],
        supportsDryRun: true,
        accent: .mint,
        pausesOnExit: true,
        category: .primary
    )

    public static let status = MoleTool(
        id: "status",
        title: "Status",
        subtitle: "Live system monitor",
        symbolName: "waveform.path.ecg",
        arguments: ["status"],
        supportsDryRun: false,
        accent: .green,
        pausesOnExit: false,
        category: .primary
    )

    public static let mainMenu = MoleTool(
        id: "mainMenu",
        title: "Main Menu",
        subtitle: "Open interactive Mole menu",
        symbolName: "terminal",
        arguments: [],
        supportsDryRun: false,
        accent: .gray,
        pausesOnExit: false,
        category: .utility
    )

    public static let history = MoleTool(
        id: "history",
        title: "Cleanup History",
        subtitle: "Review past cleanup sessions",
        symbolName: "clock.arrow.circlepath",
        arguments: ["history"],
        supportsDryRun: false,
        accent: .gray,
        pausesOnExit: true,
        category: .utility
    )

    public static let analyzeVolumes = MoleTool(
        id: "analyzeVolumes",
        title: "Analyze External Drives",
        subtitle: "Inspect /Volumes usage",
        symbolName: "externaldrive",
        arguments: ["analyze", "/Volumes"],
        supportsDryRun: false,
        accent: .purple,
        pausesOnExit: false,
        category: .utility
    )

    public static let cleanWhitelist = MoleTool(
        id: "cleanWhitelist",
        title: "Clean Whitelist",
        subtitle: "Manage protected caches",
        symbolName: "checklist",
        arguments: ["clean", "--whitelist"],
        supportsDryRun: false,
        accent: .blue,
        pausesOnExit: true,
        category: .utility
    )

    public static let optimizeWhitelist = MoleTool(
        id: "optimizeWhitelist",
        title: "Optimize Whitelist",
        subtitle: "Manage protected items",
        symbolName: "slider.horizontal.3",
        arguments: ["optimize", "--whitelist"],
        supportsDryRun: false,
        accent: .orange,
        pausesOnExit: true,
        category: .utility
    )

    public static let purgePaths = MoleTool(
        id: "purgePaths",
        title: "Purge Scan Paths",
        subtitle: "Configure project scan folders",
        symbolName: "folder.badge.gearshape",
        arguments: ["purge", "--paths"],
        supportsDryRun: false,
        accent: .teal,
        pausesOnExit: true,
        category: .utility
    )

    public static let touchID = MoleTool(
        id: "touchID",
        title: "Touch ID for Sudo",
        subtitle: "Configure Touch ID authentication",
        symbolName: "touchid",
        arguments: ["touchid"],
        supportsDryRun: false,
        accent: .green,
        pausesOnExit: true,
        category: .utility
    )

    public static let update = MoleTool(
        id: "update",
        title: "Update Mole",
        subtitle: "Check for and install updates",
        symbolName: "arrow.down.circle",
        arguments: ["update"],
        supportsDryRun: false,
        accent: .blue,
        pausesOnExit: true,
        category: .utility
    )

    public static let primaryTools: [MoleTool] = [
        .clean,
        .uninstall,
        .optimize,
        .analyze,
        .purge,
        .installer,
        .slim,
        .status
    ]

    public static let utilityTools: [MoleTool] = [
        .mainMenu,
        .history,
        .analyzeVolumes,
        .cleanWhitelist,
        .optimizeWhitelist,
        .purgePaths,
        .touchID,
        .update
    ]

    public static let allTools: [MoleTool] = primaryTools + utilityTools
}
