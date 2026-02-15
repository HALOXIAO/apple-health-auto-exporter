import Foundation
import HealthKit

/// 锚点存储管理器
/// 负责持久化 HKQueryAnchor，确保增量同步
/// 使用 UserDefaults 进行存储，支持 App Group 共享
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public final class AnchorStore: Sendable {
    // MARK: - Singleton

    public static let shared = AnchorStore()

    // MARK: - Properties

    /// 存储键前缀
    private let keyPrefix = "HealthSync.Anchor"

    /// UserDefaults 实例（可配置为 App Group）
    /// 使用 nonisolated(unsafe) 因为 UserDefaults 本身是线程安全的
    nonisolated(unsafe) private let userDefaults: UserDefaults

    // MARK: - Initialization

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    // MARK: - Public Methods

    /// 加载指定类型的锚点
    /// - Parameter type: HealthKit 数据类型
    /// - Returns: 保存的锚点，如果没有则返回 nil
    public func loadAnchor(for type: HKSampleType) -> HKQueryAnchor? {
        let key = anchorKey(for: type)
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }

        do {
            // 使用安全的反归档方式
            let anchor = try NSKeyedUnarchiver.unarchivedObject(
                ofClass: HKQueryAnchor.self,
                from: data
            )
            return anchor
        } catch {
            // 如果反序列化失败，删除损坏的数据
            userDefaults.removeObject(forKey: key)
            return nil
        }
    }

    /// 保存锚点
    /// - Parameters:
    ///   - anchor: 要保存的锚点
    ///   - type: 对应的数据类型
    public func saveAnchor(_ anchor: HKQueryAnchor, for type: HKSampleType) {
        let key = anchorKey(for: type)

        do {
            let data = try NSKeyedArchiver.archivedData(
                withRootObject: anchor,
                requiringSecureCoding: true
            )
            userDefaults.set(data, forKey: key)
        } catch {
            // 锚点序列化失败，记录日志但不崩溃
            // 下次同步时会重新获取数据
            print("[AnchorStore] Failed to serialize anchor for \(type.identifier): \(error)")
        }
    }

    /// 批量保存锚点
    /// - Parameter anchors: 类型到锚点的字典
    public func saveAnchors(_ anchors: [HKObjectType: HKQueryAnchor]) {
        for (type, anchor) in anchors {
            if let sampleType = type as? HKSampleType {
                saveAnchor(anchor, for: sampleType)
            }
        }
    }

    /// 重置指定类型的锚点
    /// - Parameter type: 要重置的数据类型
    public func resetAnchor(for type: HKSampleType) {
        let key = anchorKey(for: type)
        userDefaults.removeObject(forKey: key)
    }

    /// 重置所有锚点
    /// 用于完全重新同步的场景
    public func resetAllAnchors() {
        // 获取所有以 keyPrefix 开头的键
        let allKeys = userDefaults.dictionaryRepresentation().keys
        let anchorKeys = allKeys.filter { $0.hasPrefix(keyPrefix) }

        for key in anchorKeys {
            userDefaults.removeObject(forKey: key)
        }
    }

    /// 获取所有保存的锚点类型
    /// - Returns: 已保存锚点的类型标识符数组
    public func getStoredAnchorTypes() -> [String] {
        let allKeys = userDefaults.dictionaryRepresentation().keys
        let anchorKeys = allKeys.filter { $0.hasPrefix(keyPrefix) }

        // 移除前缀，返回类型标识符
        return anchorKeys.map { key in
            String(key.dropFirst(keyPrefix.count + 1))
        }
    }

    // MARK: - Private Methods

    /// 生成锚点存储键
    /// - Parameter type: HealthKit 数据类型
    /// - Returns: 存储键字符串
    private func anchorKey(for type: HKObjectType) -> String {
        return "\(keyPrefix).\(type.identifier)"
    }
}

// MARK: - Anchor Data Model (用于序列化)

/// 锚点数据模型
/// 用于记录锚点的元信息（可选，用于调试和审计）
public struct AnchorMetadata: Codable, Sendable {
    /// 数据类型标识符
    public let typeIdentifier: String
    /// 锚点创建/更新时间
    public let timestamp: Date
    /// 是否有效
    public let isValid: Bool

    public init(typeIdentifier: String, timestamp: Date = Date(), isValid: Bool = true) {
        self.typeIdentifier = typeIdentifier
        self.timestamp = timestamp
        self.isValid = isValid
    }
}
