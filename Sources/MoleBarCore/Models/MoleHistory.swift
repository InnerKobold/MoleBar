import Foundation

public struct MoleHistoryResponse: Codable, Sendable, Equatable {
    public let sessions: [MoleSession]
    public let deletions: [MoleDeletion]

    enum CodingKeys: String, CodingKey {
        case sessions
        case deletions
    }

    public init(sessions: [MoleSession] = [], deletions: [MoleDeletion] = []) {
        self.sessions = sessions
        self.deletions = deletions
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.sessions = try container.decodeIfPresent([MoleSession].self, forKey: .sessions) ?? []
        self.deletions = try container.decodeIfPresent([MoleDeletion].self, forKey: .deletions) ?? []
    }
}

public struct MoleSession: Codable, Sendable, Identifiable, Equatable {
    public let command: String
    public let runId: String?
    public let startedAt: String
    public let endedAt: String?
    public let items: Int?
    public let size: String?
    public let operationCount: Int?
    public let failedTasks: Int?

    public var id: String {
        runId ?? "\(command)-\(startedAt)"
    }

    enum CodingKeys: String, CodingKey {
        case command
        case runId = "run_id"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case items
        case size
        case operationCount = "operation_count"
        case failedTasks = "failed_tasks"
    }

    public init(
        command: String,
        runId: String? = nil,
        startedAt: String,
        endedAt: String? = nil,
        items: Int? = nil,
        size: String? = nil,
        operationCount: Int? = nil,
        failedTasks: Int? = nil
    ) {
        self.command = command
        self.runId = runId
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.items = items
        self.size = size
        self.operationCount = operationCount
        self.failedTasks = failedTasks
    }

    public var parsedStartDate: Date? {
        MoleSession.parseTimestamp(startedAt)
    }

    public func relativeTimeString(relativeTo referenceDate: Date = Date()) -> String {
        guard let date = parsedStartDate else {
            return startedAt
        }
        let delta = referenceDate.timeIntervalSince(date)
        if abs(delta) < 45 {
            return "Just now"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: referenceDate)
    }

    private static func parseTimestamp(_ value: String) -> Date? {
        let localFormatter = DateFormatter()
        localFormatter.locale = Locale(identifier: "en_US_POSIX")
        localFormatter.timeZone = TimeZone.current
        localFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = localFormatter.date(from: value) {
            return date
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: value) {
            return date
        }

        isoFormatter.formatOptions = [.withInternetDateTime]
        return isoFormatter.date(from: value)
    }
}

public struct MoleDeletion: Codable, Sendable, Equatable {
    public let timestamp: String?
    public let mode: String?
    public let status: String?
    public let sizeKB: Int?
    public let path: String?

    enum CodingKeys: String, CodingKey {
        case timestamp
        case mode
        case status
        case sizeKB = "size_kb"
        case path
    }

    public init(
        timestamp: String? = nil,
        mode: String? = nil,
        status: String? = nil,
        sizeKB: Int? = nil,
        path: String? = nil
    ) {
        self.timestamp = timestamp
        self.mode = mode
        self.status = status
        self.sizeKB = sizeKB
        self.path = path
    }
}

public enum MoleHistoryParser {
    public static func parse(_ data: Data) throws -> MoleHistoryResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(MoleHistoryResponse.self, from: data)
    }
}
