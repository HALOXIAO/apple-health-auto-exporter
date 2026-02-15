import Foundation
@testable import HealthSyncCore

/// Mock Background Session Manager
/// 用于测试中模拟后台上传行为
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
final class MockBackgroundSessionManager {

    // MARK: - Mock State

    /// 模拟的上传任务记录
    var uploadedFiles: [URL] = []

    /// 模拟的上传错误
    var mockUploadError: Error?

    /// 模拟的 HTTP 状态码
    var mockStatusCode: Int = 200

    /// 是否调用了 upload
    var didCallUpload = false

    /// 后台完成回调
    public var backgroundCompletionHandler: (() -> Void)?

    // MARK: - Mock Methods

    /// 模拟上传文件
    public func upload(fileURL: URL) async {
        didCallUpload = true

        if mockUploadError == nil {
            uploadedFiles.append(fileURL)
        }
    }

    /// 模拟触发后台完成回调
    func simulateBackgroundCompletion() {
        backgroundCompletionHandler?()
        backgroundCompletionHandler = nil
    }

    /// 模拟触发上传完成
    func simulateUploadCompletion(for fileURL: URL, statusCode: Int) {
        // 根据 HTTP 状态码决定是否删除文件
        switch statusCode {
        case 200...299, 400...499:
            // 成功或客户端错误，删除文件
            uploadedFiles.removeAll { $0 == fileURL }
        default:
            // 服务端错误，保留文件
            break
        }
    }

    // MARK: - Test Helpers

    /// 重置所有模拟状态
    func reset() {
        uploadedFiles = []
        mockUploadError = nil
        mockStatusCode = 200
        didCallUpload = false
        backgroundCompletionHandler = nil
    }

    /// 设置模拟的上传结果
    func setMockUploadResult(statusCode: Int, error: Error? = nil) {
        mockStatusCode = statusCode
        mockUploadError = error
    }
}
