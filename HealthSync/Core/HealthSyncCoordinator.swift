import Foundation
import HealthKit
import SwiftUI
import HealthSyncConfig
import HealthSyncModels
import HealthSyncUtilities

/// 全局协调器，负责串联 HealthKitManager, LocalCacheManager 和 BackgroundSessionManager
/// 遵循单例模式
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
@MainActor
public final class HealthSyncCoordinator: ObservableObject {
    public static let shared = HealthSyncCoordinator()

    // 状态管理
    @Published public var authStatus: HealthAuthorizationStatus = .notDetermined
    @Published public var isSyncing: Bool = false
    @Published public var lastSyncDate: Date?
    @Published public var lastSyncError: Error?

    // 核心管理器依赖
    private let healthKitManager: HealthKitManager
    private let localCacheManager: LocalCacheManager
    private let backgroundSessionManager: BackgroundSessionManager

    // 锚点存储 Key
    private let anchorStoreKey = "HealthSync.AnchorStore"

    private init() {
        self.healthKitManager = HealthKitManager.shared
        self.localCacheManager = LocalCacheManager.shared
        self.backgroundSessionManager = BackgroundSessionManager.shared
    }

    /// 启动协调器，初始化各模块
    public func start() async {
        Logger.sync.info("HealthSyncCoordinator started")

        // 1. 检查权限状态
        updateAuthStatus()

        // 2. 如果已授权，启动后台监听
        if authStatus == .authorized {
            await startBackgroundObservation()
        }

        // 3. 处理积压的上传任务
        await processPendingUploads()
    }

    /// 更新授权状态
    public func updateAuthStatus() {
        self.authStatus = healthKitManager.checkAuthorizationStatus()
    }

    /// 请求 HealthKit 权限
    public func requestPermissions() async {
        do {
            try await healthKitManager.requestPermissions()
            updateAuthStatus()

            // 授权成功后立即启动监听
            if authStatus == .authorized {
                await startBackgroundObservation()
            }
        } catch {
            Logger.sync.error("Failed to request permissions: \(error.localizedDescription)")
            lastSyncError = error
            updateAuthStatus()
        }
    }

    /// 触发同步流程 (Smart Sync)
    public func startSync() async {
        guard !isSyncing else { return }
        isSyncing = true
        lastSyncError = nil

        // 记录开始时间作为本次同步的时间戳
        let syncTimestamp = Date()
        Logger.sync.info("Smart sync started at \(syncTimestamp)...")

        do {
            // 1. 获取所有需要同步的数据类型
            let types = HealthDataTypes.observedTypes
            var newSamples: [HKSample] = []
            var newAnchors: [HKObjectType: HKQueryAnchor] = [:]

            // 2. 遍历查询增量数据
            for type in types {
                let anchor = loadAnchor(for: type)
                let (samples, newAnchor) = try await healthKitManager.fetchNewData(for: type, anchor: anchor)

                if !samples.isEmpty {
                    newSamples.append(contentsOf: samples)
                }

                if let newAnchor = newAnchor {
                    newAnchors[type] = newAnchor
                }
            }

            if newSamples.isEmpty {
                Logger.sync.info("No new data found.")
                // 即使没有新数据，也检查一下是否有积压文件需要上传
                await processPendingUploads()

                lastSyncDate = Date() // 更新同步时间，表示检查完成
                isSyncing = false
                return
            }

            Logger.sync.info("Found \(newSamples.count) new samples.")

            // 3. 数据转换
            let records = mapSamplesToRecords(newSamples)
            guard !records.isEmpty else {
                Logger.sync.info("No valid records after mapping.")
                // 保存锚点，因为我们已经处理了这些样本（虽然它们不符合我们的记录格式）
                saveAnchors(newAnchors)
                isSyncing = false
                return
            }

            let payload = SyncPayload(timestamp: syncTimestamp, records: records)

            // 4. 写入本地缓存
            try await localCacheManager.cacheData(payload)

            // 5. 保存新的锚点 (仅在成功缓存后保存)
            saveAnchors(newAnchors)

            // 6. 触发上传（处理所有积压文件）
            await processPendingUploads()

            lastSyncDate = Date()
            Logger.sync.info("Smart sync completed successfully.")

        } catch {
            // 错误处理
            if let appError = error as? AppError {
                self.lastSyncError = appError
            } else {
                self.lastSyncError = AppError.unknown(error)
            }
            Logger.sync.error("Sync failed: \(error.localizedDescription)")
        }

        isSyncing = false
    }

    /// 启动后台监听
    private func startBackgroundObservation() async {
        await healthKitManager.startObserving { [weak self] type in
            Task { @MainActor in
                self?.handleHealthKitTrigger(for: type)
            }
        }
    }

    /// 处理 HealthKit 数据变更触发
    private func handleHealthKitTrigger(for type: HKSampleType) {
        Logger.sync.info("HealthKit trigger received for: \(type.identifier)")
        Task {
            await startSync()
        }
    }

    /// 处理后台任务触发
    public func handleBackgroundTask() async {
        Logger.app.info("Handling background task...")
        await startSync()
    }

    // MARK: - Internal Helpers

    /// 处理积压的上传文件
    private func processPendingUploads() async {
        let pendingFiles = await localCacheManager.getPendingFiles()
        guard !pendingFiles.isEmpty else { return }

        Logger.sync.info("Processing \(pendingFiles.count) pending files...")

        for fileURL in pendingFiles {
            await backgroundSessionManager.upload(fileURL: fileURL)
        }
    }

    /// 将 HKSample 转换为 HealthRecord
    private func mapSamplesToRecords(_ samples: [HKSample]) -> [HealthRecord] {
        return samples.compactMap { sample in
            // 处理 QuantitySample
            if let quantitySample = sample as? HKQuantitySample {
                let quantityType = quantitySample.quantityType

                // 获取标准单位
                guard let unit = HealthDataTypes.unit(for: quantityType) else {
                    return nil
                }

                return HealthRecord(
                    type: quantityType.identifier,
                    value: quantitySample.quantity.doubleValue(for: unit),
                    unit: unit.unitString,
                    date: quantitySample.endDate,
                    sourceBundleId: quantitySample.sourceRevision.source.bundleIdentifier
                )
            }

            // TODO: 处理 CategorySample (Sleep) 和 Workout

            return nil
        }
    }

    // MARK: - Anchor Management

    private func loadAnchor(for type: HKSampleType) -> HKQueryAnchor? {
        guard let data = UserDefaults.standard.data(forKey: anchorKey(for: type)) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func saveAnchors(_ anchors: [HKObjectType: HKQueryAnchor]) {
        for (type, anchor) in anchors {
            if let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) {
                UserDefaults.standard.set(data, forKey: anchorKey(for: type))
            }
        }
    }

    private func anchorKey(for type: HKObjectType) -> String {
        return "\(anchorStoreKey).\(type.identifier)"
    }
}
