import Foundation
// Note: In a real package, you would import HealthSyncConfig here if needed.

public struct SyncPayload: Codable, Sendable {
    public let timestamp: Date
    public let records: [HealthRecord]

    public init(timestamp: Date = Date(), records: [HealthRecord]) {
        self.timestamp = timestamp
        self.records = records
    }
}

public struct HealthRecord: Codable, Sendable {
    public let type: String
    public let value: Double
    public let unit: String
    public let date: Date
    public let sourceBundleId: String

    public init(type: String, value: Double, unit: String, date: Date, sourceBundleId: String) {
        self.type = type
        self.value = value
        self.unit = unit
        self.date = date
        self.sourceBundleId = sourceBundleId
    }
}
