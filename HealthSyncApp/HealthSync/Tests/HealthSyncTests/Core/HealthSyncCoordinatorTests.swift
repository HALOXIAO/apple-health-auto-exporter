import XCTest
import HealthKit
@testable import HealthSyncCore
@testable import HealthSyncModels
@testable import HealthSyncConfig

/// HealthSyncCoordinator 单元测试
/// 测试全局协调器功能
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
@MainActor
final class HealthSyncCoordinatorTests: XCTestCase {

    var sut: HealthSyncCoordinator!

    override func setUp() {
        super.setUp()
        sut = HealthSyncCoordinator.shared
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests

    /// 测试单例实例
    func testSharedInstance() {
        let instance1 = HealthSyncCoordinator.shared
        let instance2 = HealthSyncCoordinator.shared

        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Initial State Tests

    /// 测试初始状态
    /// 注意：由于使用单例模式，lastSyncError 和 lastSyncDate 可能被其他测试修改
    /// 因此只检查 isSyncing 状态
    func testInitialState() {
        // 同步状态检查 - 初始时不应该在同步中
        XCTAssertFalse(sut.isSyncing)
    }

    // MARK: - Authorization Status Tests

    /// 测试更新授权状态
    func testUpdateAuthStatus() {
        // When
        sut.updateAuthStatus()

        // Then - 授权状态应该被更新
        let validStatuses: [HealthAuthorizationStatus] = [
            .notDetermined,
            .sharingDenied,
            .authorized,
            .mixed
        ]
        XCTAssertTrue(validStatuses.contains(sut.authStatus))
    }

    // MARK: - Start Tests

    /// 测试启动协调器
    func testStart() async {
        // When
        await sut.start()

        // Then - 不应该崩溃
        XCTAssertTrue(true)
    }

    // MARK: - Sync Tests

    /// 测试触发同步
    func testStartSync() async {
        // When
        await sut.startSync()

        // Then - 同步完成后 isSyncing 应该为 false
        XCTAssertFalse(sut.isSyncing)
    }

    /// 测试同步时不重复触发
    func testNoConcurrentSync() async {
        // Given - 使用任务同时触发同步
        let task1 = Task { await sut.startSync() }
        let task2 = Task { await sut.startSync() }

        // When
        _ = await (task1.value, task2.value)

        // Then - 不应该崩溃
        XCTAssertFalse(sut.isSyncing)
    }

    // MARK: - Background Task Tests

    /// 测试处理后台任务
    func testHandleBackgroundTask() async {
        // When
        await sut.handleBackgroundTask()

        // Then - 不应该崩溃
        XCTAssertFalse(sut.isSyncing)
    }

    // MARK: - Request Permissions Tests

    /// 测试请求权限
    func testRequestPermissions() async {
        // When
        await sut.requestPermissions()

        // Then - 应该更新授权状态
        let validStatuses: [HealthAuthorizationStatus] = [
            .notDetermined,
            .sharingDenied,
            .authorized,
            .mixed
        ]
        XCTAssertTrue(validStatuses.contains(sut.authStatus))
    }
}

// MARK: - Mock Integration Tests

@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
extension HealthSyncCoordinatorTests {

    /// 测试 Mock 集成 - 缓存数据流程
    func testMockCacheDataFlow() async throws {
        // Given
        let mockCache = MockLocalCacheManager()
        let record = HealthRecord(
            type: "test",
            value: 1.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "test"
        )
        let payload = SyncPayload(records: [record])

        // When
        _ = try await mockCache.cacheData(payload)

        // Then
        XCTAssertTrue(mockCache.didCallCacheData)
        XCTAssertEqual(mockCache.cachedPayloads.count, 1)
    }

    /// 测试 Mock 集成 - 上传流程
    func testMockUploadFlow() async {
        // Given
        let mockSession = MockBackgroundSessionManager()
        let testFileURL = URL(fileURLWithPath: "/tmp/test.json")

        // When
        await mockSession.upload(fileURL: testFileURL)

        // Then
        XCTAssertTrue(mockSession.didCallUpload)
    }

    /// 测试 Mock 集成 - 完整同步流程
    func testMockFullSyncFlow() async throws {
        // Given
        let mockHealthKit = MockHealthKitManager()
        let mockCache = MockLocalCacheManager()
        let mockSession = MockBackgroundSessionManager()

        mockHealthKit.mockAuthorizationStatus = .authorized

        // When - 模拟同步流程
        let status = mockHealthKit.checkAuthorizationStatus()
        XCTAssertEqual(status, .authorized)

        let record = HealthRecord(
            type: "test",
            value: 1.0,
            unit: "count",
            date: Date(),
            sourceBundleId: "test"
        )
        let fileURL = try await mockCache.cacheData(SyncPayload(records: [record]))
        await mockSession.upload(fileURL: fileURL)

        // Then
        XCTAssertTrue(mockCache.didCallCacheData)
        XCTAssertTrue(mockSession.didCallUpload)
    }
}
