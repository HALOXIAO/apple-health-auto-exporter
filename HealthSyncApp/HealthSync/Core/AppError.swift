import Foundation

public enum AppError: LocalizedError {
    case healthKitAuthorizationDenied
    case healthKitDataUnavailable
    case networkUnavailable
    case serverError(String)
    case unknown(Error)

    public var errorDescription: String? {
        switch self {
        case .healthKitAuthorizationDenied:
            return "无法访问健康数据"
        case .healthKitDataUnavailable:
            return "暂无健康数据"
        case .networkUnavailable:
            return "网络连接不可用"
        case .serverError(let message):
            return "服务器错误: \(message)"
        case .unknown(let error):
            return "发生未知错误: \(error.localizedDescription)"
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .healthKitAuthorizationDenied:
            return "请在“设置 > 隐私 > 健康”中允许访问。"
        case .healthKitDataUnavailable:
            return "请稍后再试，或检查健康 App 中是否有数据。"
        case .networkUnavailable:
            return "请检查您的网络连接。"
        case .serverError:
            return "请稍后重试。"
        case .unknown:
            return "请尝试重新启动应用。"
        }
    }

    public enum Action {
        case openSettings
        case retry
        case none
    }

    public var action: Action {
        switch self {
        case .healthKitAuthorizationDenied:
            return .openSettings
        case .healthKitDataUnavailable, .networkUnavailable, .serverError, .unknown:
            return .retry
        }
    }
}
