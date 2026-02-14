import Foundation
import HealthKit
import HealthSyncConfig
import HealthSyncUtilities

public enum HealthAuthorizationStatus {
    case notDetermined
    case sharingDenied
    case authorized // At least one type authorized
    case mixed      // Some authorized, some denied
}

// HealthKitError removed in favor of HealthSyncError

/// 负责 HealthKit 权限、Observer 注册、AnchoredQuery 查询
/// 封装所有与 HealthKit 交互的逻辑
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
final class HealthKitManager: Sendable {
    nonisolated(unsafe) static let shared = HealthKitManager()

    private let healthStore = HKHealthStore()

    private init() {}

    /// 检查当前的授权状态
    /// Returns: 综合的授权状态
    func checkAuthorizationStatus() -> HealthAuthorizationStatus {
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
    func requestPermissions() async throws {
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
    func startObserving(onUpdate: @escaping @Sendable (HKSampleType) -> Void) async {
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
    ///   - limit: 单次查询的最大数量 (默认 500 防止 OOM)
    /// - Returns: 元组 (查询到的样本数据, 新的锚点)
    func fetchNewData(for type: HKSampleType, anchor: HKQueryAnchor?, limit: Int = 500) async throws -> (samples: [HKSample], newAnchor: HKQueryAnchor?) {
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
                let results = samples ?? []

                continuation.resume(returning: (results, newAnchor))
            }

            healthStore.execute(query)
        }
    }
}
