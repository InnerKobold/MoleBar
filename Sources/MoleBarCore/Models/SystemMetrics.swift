import Foundation

public struct CPUTicks: Sendable, Equatable {
    public let user: UInt64
    public let system: UInt64
    public let idle: UInt64
    public let nice: UInt64

    public init(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64) {
        self.user = user
        self.system = system
        self.idle = idle
        self.nice = nice
    }

    public var total: UInt64 {
        user + system + idle + nice
    }

    public var active: UInt64 {
        user + system + nice
    }
}

public struct SystemMetrics: Sendable, Equatable {
    public let diskFreeBytes: Int64
    public let diskTotalBytes: Int64
    public let memoryUsedBytes: UInt64
    public let memoryTotalBytes: UInt64
    public let cpuUsagePercent: Double?

    public init(
        diskFreeBytes: Int64 = 0,
        diskTotalBytes: Int64 = 0,
        memoryUsedBytes: UInt64 = 0,
        memoryTotalBytes: UInt64 = 0,
        cpuUsagePercent: Double? = nil
    ) {
        self.diskFreeBytes = diskFreeBytes
        self.diskTotalBytes = diskTotalBytes
        self.memoryUsedBytes = memoryUsedBytes
        self.memoryTotalBytes = memoryTotalBytes
        self.cpuUsagePercent = cpuUsagePercent
    }

    public static let empty = SystemMetrics()

    public var diskUsedFraction: Double {
        guard diskTotalBytes > 0 else { return 0 }
        let used = max(0, diskTotalBytes - diskFreeBytes)
        return min(1.0, max(0.0, Double(used) / Double(diskTotalBytes)))
    }

    public var memoryUsedFraction: Double {
        guard memoryTotalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(memoryUsedBytes) / Double(memoryTotalBytes)))
    }

    public var memoryUsedPercent: Int {
        Int((memoryUsedFraction * 100.0).rounded())
    }

    public var formattedDiskFree: String {
        guard diskTotalBytes > 0 else { return "--" }
        return Self.formatBytes(diskFreeBytes)
    }

    public var formattedDiskTotal: String {
        guard diskTotalBytes > 0 else { return "--" }
        return Self.formatBytes(diskTotalBytes)
    }

    public var formattedMemoryUsed: String {
        guard memoryTotalBytes > 0 else { return "--" }
        return Self.formatMemoryBytes(Int64(clamping: memoryUsedBytes))
    }

    public var formattedMemoryTotal: String {
        guard memoryTotalBytes > 0 else { return "--" }
        return Self.formatMemoryBytes(Int64(clamping: memoryTotalBytes))
    }

    public var formattedCPU: String {
        guard let cpuUsagePercent else { return "--" }
        return "\(Int(cpuUsagePercent.rounded()))%"
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useGB, .useTB]
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: bytes)
    }

    private static func formatMemoryBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .memory
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: bytes)
    }
}
