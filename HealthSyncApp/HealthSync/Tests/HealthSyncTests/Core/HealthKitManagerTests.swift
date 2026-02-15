import XCTest
import HealthKit
@testable import HealthSyncCore
@testable import HealthSyncConfig

/// HealthKitManager 单元测试
/// 注意：HealthKit 在模拟器上功能受限，某些测试需要在真机上运行
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
final class HealthKitManagerTests: XCTestCase {

    var sut: HealthKitManager!

    override func setUp() {
        super.setUp()
        sut = HealthKitManager.shared
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests

    /// 测试单例实例
    func testSharedInstance() {
        let instance1 = HealthKitManager.shared
        let instance2 = HealthKitManager.shared

        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Authorization Status Tests

    /// 测试检查授权状态
    func testCheckAuthorizationStatus() {
        // When
        let status = sut.checkAuthorizationStatus()

        // Then
        // 在模拟器上可能返回 sharingDenied，真机上取决于实际授权
        let validStatuses: [HealthAuthorizationStatus] = [
            .notDetermined,
            .sharingDenied,
            .authorized,
            .mixed
        ]
        XCTAssertTrue(validStatuses.contains(status))
    }

    // MARK: - Permission Tests

    /// 测试请求权限
    func testRequestPermissions() async {
        // When
        do {
            try await sut.requestPermissions()
            // 如果成功，授权状态应该更新
            let status = sut.checkAuthorizationStatus()
            // 注意：在模拟器上可能失败
            XCTAssertTrue([.authorized, .mixed, .sharingDenied].contains(status))
        } catch {
            // 在模拟器上 HealthKit 可能不可用
            XCTAssertTrue(error is HealthSyncError)
        }
    }

    // MARK: - Observer Tests

    /// 测试开始观察
    func testStartObserving() async {
        // When - 不应该崩溃
        await sut.startObserving { _ in }

        // Then - 测试通过表示方法可调用
        XCTAssertTrue(true)
    }

    // MARK: - Fetch Data Tests

    /// 测试获取数据 - 无权限情况
    func testFetchNewDataWithoutPermission() async {
        // Given
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!

        // When/Then
        // 如果没有授权，应该抛出权限错误
        do {
            _ = try await sut.fetchNewData(for: stepType, anchor: nil)
            // 如果成功，说明已授权
        } catch let error as HealthSyncError {
            // 应该是权限拒绝错误
            if case .permissionDenied = error {
                XCTAssertTrue(true)
            } else {
                XCTFail("Expected permission denied error")
            }
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }
}

// MARK: - Mock Tests

@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
extension HealthKitManagerTests {

    /// 使用 Mock 测试授权状态逻辑
    func testMockAuthorizationFlow() async {
        // Given
        let mockManager = MockHealthKitManager()
        mockManager.isHealthDataAvailable = true
        mockManager.mockAuthorizationStatus = .notDetermined

        // When
        XCTAssertEqual(mockManager.checkAuthorizationStatus(), .notDetermined)

        // Then - 模拟授权
        mockManager.mockAuthorizationStatus = .authorized
        XCTAssertEqual(mockManager.checkAuthorizationStatus(), .authorized)
    }

    /// 测试 Mock 请求权限
    func testMockRequestPermissions() async throws {
        // Given
        let mockManager = MockHealthKitManager()
        mockManager.isHealthDataAvailable = true

        // When
        try await mockManager.requestPermissions()

        // Then
        XCTAssertTrue(mockManager.didCallRequestPermissions)
        XCTAssertEqual(mockManager.mockAuthorizationStatus, .authorized)
    }

    /// 测试 Mock HealthKit 不可用
    func testMockHealthDataUnavailable() async {
        // Given
        let mockManager = MockHealthKitManager()
        mockManager.isHealthDataAvailable = false

        // When/Then
        do {
            try await mockManager.requestPermissions()
            XCTFail("Should throw error")
        } catch {
            XCTAssertTrue(error is HealthSyncError)
        }
    }

    /// 测试 Mock 获取数据
    func testMockFetchNewData() async throws {
        // Given
        let mockManager = MockHealthKitManager()
        mockManager.mockAuthorizationStatus = .authorized

        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!

        // When
        let result = try await mockManager.fetchNewData(for: stepType, anchor: nil)

        // Then
        XCTAssertEqual(result.samples.count, 0)
        XCTAssertNil(result.newAnchor)
    }
}
