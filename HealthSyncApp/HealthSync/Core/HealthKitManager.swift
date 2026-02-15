import Foundation
import HealthKit
import HealthSyncConfig
import HealthSyncUtilities
import HealthSyncModels

// MARK: - Authorization Status

/// HealthKit 授权状态
public enum HealthAuthorizationStatus: Sendable, Equatable {
    /// 未确定（用户尚未做出选择）
    case notDetermined
    /// 共享被拒绝
    case sharingDenied
    /// 已授权（至少一个类型被授权）
    case authorized
    /// 混合状态（部分授权，部分拒绝）
    case mixed
}

// MARK: - HealthKit Manager Protocol

/// HealthKit 管理器协议
/// 用于依赖注入和测试
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public protocol HealthKitManaging: Sendable {
    /// 检查当前授权状态
    func checkAuthorizationStatus() -> HealthAuthorizationStatus
    /// 请求 HealthKit 读取权限
    func requestPermissions() async throws
    /// 注册后台观察查询
    func startObserving(onUpdate: @escaping @Sendable (HKSampleType) -> Void) async
    /// 执行锚点查询
    func fetchNewData(for type: HKSampleType, anchor: HKQueryAnchor?, limit: Int) async throws -> (samples: [HKSample], newAnchor: HKQueryAnchor?)
}

// MARK: - HealthKit Manager Implementation

/// HealthKit 管理器
/// 负责 HealthKit 权限、Observer 注册、AnchoredQuery 查询
/// 封装所有与 HealthKit 交互的逻辑
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public final class HealthKitManager: HealthKitManaging, Sendable {
    public static let shared = HealthKitManager()

    private let healthStore = HKHealthStore()
    private let anchorStore: AnchorStore

    // MARK: - Initialization

    public init(anchorStore: AnchorStore = .shared) {
        self.anchorStore = anchorStore
    }

    /// 检查当前的授权状态
    /// Returns: 综合的授权状态
    public func checkAuthorizationStatus() -> HealthAuthorizationStatus {
        guard HKHealthStore.isHealthDataAvailable() else {
            return .sharingDenied
        }

        var hasAuthorized = false
        var hasDenied = false
        var hasNotDetermined = false

        for type in HealthDataTypes.observedTypes {
            let status = healthStore.authorizationStatus(for: type)
            switch status {
            case .sharingAuthorized:
                hasAuthorized = true
            case .sharingDenied:
                hasDenied = true
            case .notDetermined:
                hasNotDetermined = true
            @unknown default:
                hasNotDetermined = true
            }
        }

        if hasNotDetermined { return .notDetermined }
        if hasAuthorized { return .authorized } // If at least one is authorized, we consider it 'authorized' for the app flow
        if hasDenied { return .sharingDenied }

        return .notDetermined
    }

    /// 请求 HealthKit 读取权限
    /// 仅在 UI 明确触发时调用
    public func requestPermissions() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthSyncError.healthDataUnavailable
        }

        let typesToRead = HealthDataTypes.observedTypes

        // Request read-only access (toShare is empty)
        try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
    }

    /// 注册后台观察查询 (HKObserverQuery)
    /// 允许 App 在数据变更时被唤醒
    /// - Parameter onUpdate: 当检测到数据变化时的回调，参数为变更的类型
    public func startObserving(onUpdate: @escaping @Sendable (HKSampleType) -> Void) async {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        for type in HealthDataTypes.observedTypes {
            // 1. Enable Background Delivery
            do {
                try await healthStore.enableBackgroundDelivery(for: type, frequency: .immediate)
            } catch {
                Logger.healthKit.error("Failed to enable background delivery for \(type.identifier): \(error.localizedDescription)")
                continue
            }

            // 2. Register Observer Query
            let query = HKObserverQuery(sampleType: type, predicate: nil) { _, _, error in
                if let error = error {
                    Logger.healthKit.error("Observer query error for \(type.identifier): \(error.localizedDescription)")
                    return
                }
                // Notify coordinator
                onUpdate(type)
            }

            healthStore.execute(query)
        }
    }

    /// 执行锚点查询 (HKAnchoredObjectQuery) 以获取增量数据
    /// - Parameters:
    ///   - type: 需要查询的数据类型
    ///   - anchor: 上次同步的锚点 (如果首次同步则为 nil)
    ///   - limit: 单次查询的最大数量 (默认使用配置值)
    /// - Returns: 元组 (查询到的样本数据, 新的锚点)
    public func fetchNewData(for type: HKSampleType, anchor: HKQueryAnchor?, limit: Int = 500) async throws -> (samples: [HKSample], newAnchor: HKQueryAnchor?) {
        // Critical: Strict Pre-flight check
        // Ensure we explicitly have authorization before querying.
        // This prevents silent failures or empty data returns when permissions are missing.
        let status = healthStore.authorizationStatus(for: type)
        guard status == .sharingAuthorized else {
            // Throwing explicit error allows UI to prompt user to settings
            throw HealthSyncError.permissionDenied(type)
        }

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKAnchoredObjectQuery(
                type: type,
                predicate: nil,
                anchor: anchor,
                limit: limit
            ) { _, samples, deletedObjects, newAnchor, error in

                if let error = error {
                    continuation.resume(throwing: HealthSyncError.queryFailed(error))
                    return
                }

                // We only care about added/modified samples for now
                // Deleted objects handling can be added later if needed
                _ = deletedObjects // 保留以备后用
                let results = samples ?? []

                continuation.resume(returning: (results, newAnchor))
            }

            healthStore.execute(query)
        }
    }

    // MARK: - Anchor Management Helpers

    /// 便捷方法：获取指定类型的锚点
    public func getAnchor(for type: HKSampleType) -> HKQueryAnchor? {
        return anchorStore.loadAnchor(for: type)
    }

    /// 便捷方法：保存锚点
    public func saveAnchor(_ anchor: HKQueryAnchor, for type: HKSampleType) {
        anchorStore.saveAnchor(anchor, for: type)
    }
}
