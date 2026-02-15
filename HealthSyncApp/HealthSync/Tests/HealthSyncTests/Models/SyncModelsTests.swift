import XCTest
@testable import HealthSyncModels

/// SyncModels 单元测试
/// 测试 HealthRecord 和 SyncPayload 模型的编解码和数据正确性
final class SyncModelsTests: XCTestCase {

    // MARK: - HealthRecord Tests

    /// 测试 HealthRecord 初始化
    func testHealthRecordInitialization() {
        // Given
        let type = "HKQuantityTypeIdentifierStepCount"
        let value = 1000.0
        let unit = "count"
        let date = Date()
        let sourceBundleId = "com.apple.health"

        // When
        let record = HealthRecord(
            type: type,
            value: value,
            unit: unit,
            date: date,
            sourceBundleId: sourceBundleId
        )

        // Then
        XCTAssertEqual(record.type, type)
        XCTAssertEqual(record.value, value)
        XCTAssertEqual(record.unit, unit)
        XCTAssertEqual(record.date, date)
        XCTAssertEqual(record.sourceBundleId, sourceBundleId)
    }

    /// 测试 HealthRecord Codable 编码
    func testHealthRecordEncoding() throws {
        // Given
        let record = HealthRecord(
            type: "HKQuantityTypeIdentifierStepCount",
            value: 1000.0,
            unit: "count",
            date: Date(timeIntervalSince1970: 1700000000),
            sourceBundleId: "com.apple.health"
        )

        // When
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(record)

        // Then
        XCTAssertGreaterThan(data.count, 0)

        // 验证 JSON 结构
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertNotNil(json)
        XCTAssertEqual(json?["type"] as? String, "HKQuantityTypeIdentifierStepCount")
        XCTAssertEqual(json?["value"] as? Double, 1000.0)
        XCTAssertEqual(json?["unit"] as? String, "count")
        XCTAssertEqual(json?["sourceBundleId"] as? String, "com.apple.health")
    }

    /// 测试 HealthRecord Codable 解码
    func testHealthRecordDecoding() throws {
        // Given
        let jsonString = """
        {
            "type": "HKQuantityTypeIdentifierHeartRate",
            "value": 72.0,
            "unit": "count/min",
            "date": "2024-01-15T10:30:00Z",
            "sourceBundleId": "com.apple.health"
        }
        """
        let data = jsonString.data(using: .utf8)!

        // When
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let record = try decoder.decode(HealthRecord.self, from: data)

        // Then
        XCTAssertEqual(record.type, "HKQuantityTypeIdentifierHeartRate")
        XCTAssertEqual(record.value, 72.0)
        XCTAssertEqual(record.unit, "count/min")
        XCTAssertEqual(record.sourceBundleId, "com.apple.health")
    }

    /// 测试 HealthRecord Sendable 协议
    func testHealthRecordSendable() {
        // HealthRecord 是值类型且符合 Sendable
        let record = HealthRecord(
            type: "test",
            value: 1.0,
            unit: "test",
            date: Date(),
            sourceBundleId: "test"
        )

        // 在并发上下文中使用
        Task {
            _ = record
        }
    }

    // MARK: - SyncPayload Tests

    /// 测试 SyncPayload 初始化
    func testSyncPayloadInitialization() {
        // Given
        let records = [
            HealthRecord(
                type: "HKQuantityTypeIdentifierStepCount",
                value: 1000.0,
                unit: "count",
                date: Date(),
                sourceBundleId: "com.apple.health"
            )
        ]

        // When
        let payload = SyncPayload(records: records)

        // Then
        XCTAssertEqual(payload.records.count, 1)
        XCTAssertNotNil(payload.timestamp)
    }

    /// 测试 SyncPayload 自定义时间戳
    func testSyncPayloadWithCustomTimestamp() {
        // Given
        let customDate = Date(timeIntervalSince1970: 1700000000)
        let records: [HealthRecord] = []

        // When
        let payload = SyncPayload(timestamp: customDate, records: records)

        // Then
        XCTAssertEqual(payload.timestamp, customDate)
        XCTAssertEqual(payload.records.count, 0)
    }

    /// 测试 SyncPayload Codable 编解码
    func testSyncPayloadCodable() throws {
        // Given
        let record = HealthRecord(
            type: "HKQuantityTypeIdentifierStepCount",
            value: 5000.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "com.apple.health"
        )
        let originalPayload = SyncPayload(records: [record])

        // When
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(originalPayload)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decodedPayload = try decoder.decode(SyncPayload.self, from: data)

        // Then
        XCTAssertEqual(decodedPayload.records.count, 1)
        XCTAssertEqual(decodedPayload.records.first?.type, record.type)
        XCTAssertEqual(decodedPayload.records.first?.value, record.value)
    }

    /// 测试空记录的 SyncPayload
    func testSyncPayloadEmptyRecords() throws {
        // Given
        let payload = SyncPayload(records: [])

        // When
        let encoder = JSONEncoder()
        let data = try encoder.encode(payload)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SyncPayload.self, from: data)

        // Then
        XCTAssertEqual(decoded.records.count, 0)
    }

    /// 测试多条记录的 SyncPayload
    func testSyncPayloadMultipleRecords() {
        // Given
        let records = [
            HealthRecord(
                type: "HKQuantityTypeIdentifierStepCount",
                value: 1000.0,
                unit: "count",
                date: Date(),
                sourceBundleId: "com.apple.health"
            ),
            HealthRecord(
                type: "HKQuantityTypeIdentifierHeartRate",
                value: 72.0,
                unit: "count/min",
                date: Date(),
                sourceBundleId: "com.apple.health"
            ),
            HealthRecord(
                type: "HKQuantityTypeIdentifierActiveEnergyBurned",
                value: 50.0,
                unit: "kcal",
                date: Date(),
                sourceBundleId: "com.apple.health"
            )
        ]

        // When
        let payload = SyncPayload(records: records)

        // Then
        XCTAssertEqual(payload.records.count, 3)
    }
}
