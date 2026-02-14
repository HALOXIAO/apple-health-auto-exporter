import Foundation
import HealthKit

@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
public enum HealthSyncError: Error, LocalizedError {
    case healthDataUnavailable
    case permissionDenied(HKSampleType?)
    case queryFailed(Error)
    case networkUnavailable

    public var errorDescription: String? {
        switch self {
        case .healthDataUnavailable:
            return "此设备不支持健康数据 (Health Data Unavailable)。"
        case .permissionDenied(let type):
            if let type = type {
                return "访问被拒绝: 无法读取 \(type.identifier)。请在设置中开启权限。"
            }
            return "访问被拒绝: 请在设置中开启健康数据权限。"
        case .queryFailed(let error):
            return "查询失败: \(error.localizedDescription)"
        case .networkUnavailable:
            return "网络不可用。"
        }
    }
}
