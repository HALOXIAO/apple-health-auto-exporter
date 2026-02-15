import Foundation
import HealthKit
@testable import HealthSyncCore
@testable import HealthSyncConfig

/// Mock HealthKit Manager
/// 用于测试中模拟 HealthKit 行为
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
final class MockHealthKitManager: Sendable {

    // MARK: - Mock State

    /// 模拟的健康数据是否可用
    nonisolated(unsafe) var isHealthDataAvailable: Bool = true

    /// 模拟的授权状态
    nonisolated(unsafe) var mockAuthorizationStatus: HealthAuthorizationStatus = .notDetermined

    /// 模拟的样本数据（按类型存储）
    nonisolated(unsafe) var mockSamples: [HKSampleType: [HKSample]] = [:]

    /// 模拟的查询锚点
    nonisolated(unsafe) var mockAnchors: [HKSampleType: HKQueryAnchor] = [:]

    /// 模拟的查询错误
    nonisolated(unsafe) var mockQueryError: Error?

    /// 是否调用了 requestPermissions
    nonisolated(unsafe) var didCallRequestPermissions = false

    /// 是否调用了 startObserving
    nonisolated(unsafe) var didCallStartObserving = false

    // MARK: - Mock Methods

    /// 模拟检查授权状态
    func checkAuthorizationStatus() -> HealthAuthorizationStatus {
        return mockAuthorizationStatus
    }

    /// 模拟请求权限
    func requestPermissions() async throws {
        didCallRequestPermissions = true

        guard isHealthDataAvailable else {
            throw HealthSyncError.healthDataUnavailable
        }

        // 模拟授权成功
        mockAuthorizationStatus = .authorized
    }

    /// 模拟开始观察
    func startObserving(onUpdate: @escaping @Sendable (HKSampleType) -> Void) async {
        didCallStartObserving = true
        // 在测试中不实际触发回调
    }

    /// 模拟获取新数据
    func fetchNewData(
        for type: HKSampleType,
        anchor: HKQueryAnchor?,
        limit: Int = 500
    ) async throws -> (samples: [HKSample], newAnchor: HKQueryAnchor?) {
        // 检查是否应该抛出错误
        if let error = mockQueryError {
            throw error
        }

        // 检查授权状态
        guard mockAuthorizationStatus == .authorized else {
            throw HealthSyncError.permissionDenied(type)
        }

        // 返回模拟数据
        let samples = mockSamples[type] ?? []
        let newAnchor = mockAnchors[type]

        return (samples, newAnchor)
    }

    // MARK: - Test Helpers

    /// 重置所有模拟状态
    func reset() {
        isHealthDataAvailable = true
        mockAuthorizationStatus = .notDetermined
        mockSamples = [:]
        mockAnchors = [:]
        mockQueryError = nil
        didCallRequestPermissions = false
        didCallStartObserving = false
    }

    /// 添加模拟样本数据
    func addMockSamples(_ samples: [HKSample], for type: HKSampleType) {
        mockSamples[type] = samples
    }
}
