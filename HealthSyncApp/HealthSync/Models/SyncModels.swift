import Foundation

// MARK: - Sync Payload

/// 同步载荷，包含设备信息和健康数据记录
/// 用于上传到服务器的数据结构
public struct SyncPayload: Codable, Sendable {
    /// 载荷生成时间戳
    public let timestamp: Date
    /// 设备信息
    public let device: DeviceInfo
    /// 健康数据记录数组
    public let records: [HealthRecord]

    public init(timestamp: Date = Date(), device: DeviceInfo = DeviceInfo.current, records: [HealthRecord]) {
        self.timestamp = timestamp
        self.device = device
        self.records = records
    }
}

// MARK: - Device Info

/// 设备信息模型
/// 包含设备标识和系统信息
public struct DeviceInfo: Codable, Sendable {
    /// 设备唯一标识符 (使用 identifierForVendor)
    public let deviceId: String
    /// 设备名称 (如 "iPhone 15 Pro")
    public let deviceName: String
    /// 系统版本 (如 "17.0")
    public let systemVersion: String
    /// App 版本号
    public let appVersion: String
    /// App 构建号
    public let buildNumber: String

    /// 获取当前设备信息
    public static var current: DeviceInfo {
        DeviceInfo(
            deviceId: DeviceInfo.getDeviceId(),
            deviceName: DeviceInfo.getDeviceName(),
            systemVersion: DeviceInfo.getSystemVersion(),
            appVersion: DeviceInfo.getAppVersion(),
            buildNumber: DeviceInfo.getBuildNumber()
        )
    }

    public init(
        deviceId: String,
        deviceName: String,
        systemVersion: String,
        appVersion: String,
        buildNumber: String
    ) {
        self.deviceId = deviceId
        self.deviceName = deviceName
        self.systemVersion = systemVersion
        self.appVersion = appVersion
        self.buildNumber = buildNumber
    }

    private static func getDeviceId() -> String {
        // 使用 App Group UserDefaults 存储 device ID
        // 这样可以在 App 和 Extension 之间共享
        let key = "HealthSync.DeviceId"
        if let existingId = UserDefaults.standard.string(forKey: key) {
            return existingId
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: key)
        return newId
    }

    private static func getDeviceName() -> String {
        // 返回设备型号，避免使用已弃用的 UIDevice.current.name
        var systemInfo = utsname()
        _ = uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }

    private static func getSystemVersion() -> String {
        // 使用 ProcessInfo 获取系统版本，跨平台兼容
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    private static func getAppVersion() -> String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private static func getBuildNumber() -> String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

// MARK: - Health Record

/// 健康数据记录
/// 代表单个健康数据样本的序列化形式
public struct HealthRecord: Codable, Sendable {
    /// 数据类型标识符 (如 "HKQuantityTypeIdentifierStepCount")
    public let type: String
    /// 数值
    public let value: Double
    /// 单位字符串 (如 "count", "kcal")
    public let unit: String
    /// 数据采集时间
    public let date: Date
    /// 数据来源 Bundle ID
    public let sourceBundleId: String
    /// 可选的元数据
    public let metadata: [String: String]?

    public init(
        type: String,
        value: Double,
        unit: String,
        date: Date,
        sourceBundleId: String,
        metadata: [String: String]? = nil
    ) {
        self.type = type
        self.value = value
        self.unit = unit
        self.date = date
        self.sourceBundleId = sourceBundleId
        self.metadata = metadata
    }
}

// MARK: - Sync Status

/// 同步状态
/// 用于 UI 显示和状态追踪
public enum SyncStatus: Codable, Sendable, Equatable {
    /// 空闲状态
    case idle
    /// 同步中
    case syncing
    /// 同步成功
    case success(Date)
    /// 同步失败
    case failed(String)

    public var isActive: Bool {
        if case .syncing = self { return true }
        return false
    }
}

// MARK: - Sync Statistics

/// 同步统计信息
/// 用于仪表板展示
public struct SyncStatistics: Codable, Sendable {
    /// 最后同步时间
    public let lastSyncDate: Date?
    /// 待上传文件数
    public let pendingUploadCount: Int
    /// 总已同步记录数
    public let totalRecordsSynced: Int
    /// 最后同步错误信息
    public let lastError: String?

    public init(
        lastSyncDate: Date? = nil,
        pendingUploadCount: Int = 0,
        totalRecordsSynced: Int = 0,
        lastError: String? = nil
    ) {
        self.lastSyncDate = lastSyncDate
        self.pendingUploadCount = pendingUploadCount
        self.totalRecordsSynced = totalRecordsSynced
        self.lastError = lastError
    }

    public static let empty = SyncStatistics()
}
