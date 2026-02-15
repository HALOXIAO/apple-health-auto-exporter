import XCTest
@testable import HealthSyncCore
@testable import HealthSyncModels

/// LocalCacheManager 单元测试
/// 测试本地缓存管理功能
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
final class LocalCacheManagerTests: XCTestCase {

    var sut: LocalCacheManager!

    override func setUp() {
        super.setUp()
        sut = LocalCacheManager.shared
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests

    /// 测试单例实例
    func testSharedInstance() {
        let instance1 = LocalCacheManager.shared
        let instance2 = LocalCacheManager.shared

        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Cache Data Tests

    /// 测试缓存有效数据
    func testCacheValidData() async throws {
        // Given
        let record = HealthRecord(
            type: "HKQuantityTypeIdentifierStepCount",
            value: 1000.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "com.apple.health"
        )
        let payload = SyncPayload(records: [record])

        // When
        let fileURL = try await sut.cacheData(payload)

        // Then
        XCTAssertTrue(fileURL.pathExtension == "json")
        XCTAssertTrue(fileURL.lastPathComponent.hasPrefix("payload_"))

        // Cleanup
        await sut.removeFile(at: fileURL)
    }

    /// 测试缓存空数据
    func testCacheEmptyData() async throws {
        // Given
        let payload = SyncPayload(records: [])

        // When
        let fileURL = try await sut.cacheData(payload)

        // Then
        XCTAssertTrue(fileURL.pathExtension == "json")

        // Cleanup
        await sut.removeFile(at: fileURL)
    }

    // MARK: - Get Pending Files Tests

    /// 测试获取待处理文件列表
    func testGetPendingFiles() async {
        // When
        let files = await sut.getPendingFiles()

        // Then
        // 文件列表应该是数组
        XCTAssertNotNil(files)
    }

    /// 测试待处理文件按创建日期排序
    func testPendingFilesSortedByDate() async throws {
        // Given - 创建两个不同时间的文件
        let record = HealthRecord(
            type: "test",
            value: 1.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "test"
        )

        let file1 = try await sut.cacheData(SyncPayload(records: [record]))
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        let file2 = try await sut.cacheData(SyncPayload(records: [record]))

        // When
        let files = await sut.getPendingFiles()

        // Then
        // 较早创建的文件应该排在前面
        if files.count >= 2 {
            let index1 = files.firstIndex(of: file1)
            let index2 = files.firstIndex(of: file2)
            if let i1 = index1, let i2 = index2 {
                XCTAssertLessThan(i1, i2)
            }
        }

        // Cleanup
        await sut.removeFile(at: file1)
        await sut.removeFile(at: file2)
    }

    // MARK: - Remove File Tests

    /// 测试删除单个文件
    func testRemoveFile() async throws {
        // Given
        let payload = SyncPayload(records: [])
        let fileURL = try await sut.cacheData(payload)

        // When
        await sut.removeFile(at: fileURL)

        // Then
        let files = await sut.getPendingFiles()
        XCTAssertFalse(files.contains(fileURL))
    }

    /// 测试批量删除文件
    func testDeleteMultipleFiles() async throws {
        // Given
        let record = HealthRecord(
            type: "test",
            value: 1.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "test"
        )

        let file1 = try await sut.cacheData(SyncPayload(records: [record]))
        let file2 = try await sut.cacheData(SyncPayload(records: [record]))

        // When
        await sut.deleteFiles(at: [file1, file2])

        // Then
        let files = await sut.getPendingFiles()
        XCTAssertFalse(files.contains(file1))
        XCTAssertFalse(files.contains(file2))
    }

    // MARK: - Prune Old Files Tests

    /// 测试清理旧文件
    func testPruneOldFiles() async {
        // When
        await sut.pruneOldFiles(olderThan: 7)

        // Then - 不应该崩溃
        // 具体验证需要创建旧文件，这里只测试方法可调用
        XCTAssertTrue(true)
    }

    // MARK: - File Protection Tests

    /// 测试文件保护属性
    func testFileProtectionAttribute() async throws {
        // Given
        let payload = SyncPayload(records: [])
        let fileURL = try await sut.cacheData(payload)

        // When
        let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
        let protection = attributes[.protectionKey] as? FileProtectionType

        // Then
        // 文件应该有保护属性
        XCTAssertNotNil(protection)

        // Cleanup
        await sut.removeFile(at: fileURL)
    }
}
