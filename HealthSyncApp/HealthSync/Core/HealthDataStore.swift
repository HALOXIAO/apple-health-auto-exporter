import Foundation
import HealthKit
import HealthSyncUtilities

/// 抽象 HealthKit 操作的协议，方便 Mock 和测试
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public protocol HealthDataStoreProtocol {
    func requestAuthorization(toShare typesToShare: Set<HKSampleType>?, read typesToRead: Set<HKObjectType>?) async throws
    func execute(_ query: HKQuery)
    func enableBackgroundDelivery(for type: HKObjectType, frequency: HKUpdateFrequency) async throws
}

/// 真实的 HealthKit 实现
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public class HealthKitStore: HealthDataStoreProtocol {
    private let store = HKHealthStore()

    public init() {}

    public func requestAuthorization(toShare typesToShare: Set<HKSampleType>?, read typesToRead: Set<HKObjectType>?) async throws {
        try await store.requestAuthorization(toShare: typesToShare ?? [], read: typesToRead ?? [])
    }

    public func execute(_ query: HKQuery) {
        store.execute(query)
    }

    public func enableBackgroundDelivery(for type: HKObjectType, frequency: HKUpdateFrequency) async throws {
        try await store.enableBackgroundDelivery(for: type, frequency: frequency)
    }
}

/// 模拟数据的 Mock 实现 (God Mode)
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public class MockHealthStore: HealthDataStoreProtocol {
    public init() {}

    public func requestAuthorization(toShare typesToShare: Set<HKSampleType>?, read typesToRead: Set<HKObjectType>?) async throws {
        Logger.info("MockHealthStore: Authorization requested", categoryName: "Mock")
        // 模拟 1 秒延迟
        try await Task.sleep(nanoseconds: 1 * 1_000_000_000)
        Logger.info("MockHealthStore: Authorization granted", categoryName: "Mock")
    }

    public func execute(_ query: HKQuery) {
        Logger.info("MockHealthStore: Query executed - \(type(of: query))", categoryName: "Mock")

        // 简单的 Mock 逻辑：如果是 ObserverQuery，直接触发回调
        if let observerQuery = query as? HKObserverQuery {
            // 注意：这里很难直接触发 HKObserverQuery 的私有回调，通常 Mock 需要配合 Wrapper 层。
            // 简单起见，我们仅记录日志。真实测试中建议将 Query 结果处理逻辑抽离单独测试。
            Logger.debug("MockHealthStore: ObserverQuery started (simulated)", categoryName: "Mock")
        }
    }

    public func enableBackgroundDelivery(for type: HKObjectType, frequency: HKUpdateFrequency) async throws {
        Logger.info("MockHealthStore: Background delivery enabled for \(type.identifier)", categoryName: "Mock")
    }

    // 额外的 Mock 辅助方法
    public func simulateNewData() {
        Logger.info("MockHealthStore: 💉 Simulating incoming HealthKit data...", categoryName: "Mock")
        // 这里可以触发一个通知，或者如果架构中使用了 Combine/AsyncStream，在这里发送数据
    }
}
