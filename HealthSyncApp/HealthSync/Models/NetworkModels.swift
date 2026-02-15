import Foundation

// MARK: - Server Response Models

/// 服务器响应基类
public struct ServerResponse<T: Codable & Sendable>: Codable, Sendable {
    /// 是否成功
    public let success: Bool
    /// 响应数据
    public let data: T?
    /// 错误信息
    public let error: ServerErrorInfo?
    /// 服务器时间戳
    public let timestamp: Date?

    public init(success: Bool, data: T? = nil, error: ServerErrorInfo? = nil, timestamp: Date? = nil) {
        self.success = success
        self.data = data
        self.error = error
        self.timestamp = timestamp
    }
}

/// 服务器错误信息
public struct ServerErrorInfo: Codable, Sendable {
    /// 错误代码
    public let code: String
    /// 错误消息
    public let message: String
    /// 重试建议（秒）
    public let retryAfter: Int?

    public init(code: String, message: String, retryAfter: Int? = nil) {
        self.code = code
        self.message = message
        self.retryAfter = retryAfter
    }
}

// MARK: - Sync Response

/// 同步响应数据
public struct SyncResponseData: Codable, Sendable {
    /// 接收的记录数
    public let recordsReceived: Int
    /// 服务器处理时间（毫秒）
    public let processingTime: Double?
    /// 是否需要重试
    public let shouldRetry: Bool

    public init(recordsReceived: Int, processingTime: Double? = nil, shouldRetry: Bool = false) {
        self.recordsReceived = recordsReceived
        self.processingTime = processingTime
        self.shouldRetry = shouldRetry
    }
}

// MARK: - Upload Task Info

/// 上传任务信息
/// 用于追踪后台上传任务状态
public struct UploadTaskInfo: Codable, Sendable, Identifiable {
    public var id: String { String(taskId) }

    /// 任务 ID
    public let taskId: Int
    /// 文件 URL
    public let fileURL: String
    /// 文件名
    public let fileName: String
    /// 创建时间
    public let createdAt: Date
    /// 文件大小（字节）
    public let fileSize: Int64
    /// 当前状态
    public var status: UploadStatus
    /// 重试次数
    public var retryCount: Int
    /// 最后错误信息
    public var lastError: String?

    public init(
        taskId: Int,
        fileURL: String,
        fileName: String,
        createdAt: Date = Date(),
        fileSize: Int64,
        status: UploadStatus = .pending,
        retryCount: Int = 0,
        lastError: String? = nil
    ) {
        self.taskId = taskId
        self.fileURL = fileURL
        self.fileName = fileName
        self.createdAt = createdAt
        self.fileSize = fileSize
        self.status = status
        self.retryCount = retryCount
        self.lastError = lastError
    }
}

/// 上传状态
public enum UploadStatus: String, Codable, Sendable {
    /// 等待中
    case pending
    /// 上传中
    case uploading
    /// 已完成
    case completed
    /// 失败（将重试）
    case failed
    /// 已放弃（超过重试次数或 4xx 错误）
    case abandoned
}
