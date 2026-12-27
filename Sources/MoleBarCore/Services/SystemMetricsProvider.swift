import Darwin
import Foundation

public final class SystemMetricsProvider: @unchecked Sendable {
    private let lock = NSLock()
    private var previousTicks: CPUTicks?

    public init() {}

    public func sample() -> SystemMetrics {
        let (diskFree, diskTotal) = Self.readDiskSpace()
        let (memUsed, memTotal) = Self.readMemoryUsage()
        let currentTicks = Self.readCPUTicks()

        let cpuPercent: Double?
        lock.lock()
        if let currentTicks {
            if let prev = previousTicks {
                cpuPercent = Self.computeCPUUsage(previous: prev, current: currentTicks)
            } else {
                cpuPercent = nil
            }
            previousTicks = currentTicks
        } else {
            cpuPercent = nil
        }
        lock.unlock()

        return SystemMetrics(
            diskFreeBytes: diskFree,
            diskTotalBytes: diskTotal,
            memoryUsedBytes: memUsed,
            memoryTotalBytes: memTotal,
            cpuUsagePercent: cpuPercent
        )
    }

    public static func computeCPUUsage(previous: CPUTicks, current: CPUTicks) -> Double? {
        guard current.total >= previous.total, current.active >= previous.active else {
            return nil
        }
        let totalDelta = current.total - previous.total
        guard totalDelta > 0 else {
            return nil
        }
        let activeDelta = current.active - previous.active
        let percent = (Double(activeDelta) / Double(totalDelta)) * 100.0
        return min(100.0, max(0.0, percent))
    }

    private static func readDiskSpace() -> (free: Int64, total: Int64) {
        let rootURL = URL(fileURLWithPath: "/")
        let keys: Set<URLResourceKey> = [
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey,
            .volumeTotalCapacityKey
        ]

        guard let values = try? rootURL.resourceValues(forKeys: keys) else {
            return (0, 0)
        }

        let total = Int64(values.volumeTotalCapacity ?? 0)
        let free: Int64
        if let importantFree = values.volumeAvailableCapacityForImportantUsage, importantFree > 0 {
            free = importantFree
        } else if let basicFree = values.volumeAvailableCapacity, basicFree > 0 {
            free = Int64(basicFree)
        } else {
            var stats = statfs()
            if statfs("/", &stats) == 0 {
                free = Int64(stats.f_bavail) * Int64(stats.f_bsize)
            } else {
                free = 0
            }
        }
        return (free, total)
    }

    private static func readMemoryUsage() -> (used: UInt64, total: UInt64) {
        let totalMemory = ProcessInfo.processInfo.physicalMemory
        let pageSize = UInt64(sysconf(_SC_PAGESIZE))

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &vmStats) { statsPtr in
            statsPtr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return (0, totalMemory)
        }

        let activePages = UInt64(vmStats.active_count)
        let wiredPages = UInt64(vmStats.wire_count)
        let compressedPages = UInt64(vmStats.compressor_page_count)
        let usedBytes = min(totalMemory, (activePages + wiredPages + compressedPages) * pageSize)
        return (usedBytes, totalMemory)
    }

    private static func readCPUTicks() -> CPUTicks? {
        var cpuLoad = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &cpuLoad) { loadPtr in
            loadPtr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return nil
        }

        return CPUTicks(
            user: UInt64(cpuLoad.cpu_ticks.0),
            system: UInt64(cpuLoad.cpu_ticks.1),
            idle: UInt64(cpuLoad.cpu_ticks.2),
            nice: UInt64(cpuLoad.cpu_ticks.3)
        )
    }
}
