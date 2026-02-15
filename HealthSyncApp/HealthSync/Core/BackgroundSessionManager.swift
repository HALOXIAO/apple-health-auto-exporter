import Foundation
import HealthSyncConfig
import HealthSyncUtilities

/// 托管后台 URLSession 上传任务
/// 处理文件上传队列与网络回调
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
public final class BackgroundSessionManager: NSObject {
    public static let shared = BackgroundSessionManager()

    /// 系统后台任务完成回调
    public var backgroundCompletionHandler: (() -> Void)?

    private var session: URLSession!

    private override init() {
        super.init()
        setupSession()
    }

    /// 配置后台 URLSession
    private func setupSession() {
        // 使用配置中的 Identifier
        let config = URLSessionConfiguration.background(withIdentifier: SyncConfiguration.backgroundSessionId)
        config.sessionSendsLaunchEvents = true
        config.isDiscretionary = false // 设为 false 以便尽快上传

        // 确保在后台也能重试
        config.timeoutIntervalForResource = 300

        self.session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }

    /// 提交文件上传任务
    /// - Parameter fileURL: 本地文件路径
    public func upload(fileURL: URL) async {
        // 构建 Request
        var request = URLRequest(url: SyncConfiguration.defaultServerURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("HealthSync-iOS", forHTTPHeaderField: "User-Agent")

        // 创建后台上传任务
        let task = session.uploadTask(with: request, fromFile: fileURL)

        // 将文件路径存储在 taskDescription 中，以便在回调时识别
        task.taskDescription = fileURL.absoluteString

        task.resume()

        Logger.sync.info("Enqueued background upload for: \(fileURL.lastPathComponent)")
    }
}

// MARK: - URLSessionDelegate & URLSessionTaskDelegate
extension BackgroundSessionManager: URLSessionDelegate, URLSessionTaskDelegate {

    public func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Logger.sync.info("Background session finished events.")
        DispatchQueue.main.async {
            self.backgroundCompletionHandler?()
            self.backgroundCompletionHandler = nil
        }
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let fileURLString = task.taskDescription,
              let fileURL = URL(string: fileURLString) else {
            Logger.sync.error("Completed task with no file URL in description")
            return
        }

        if let error = error {
            Logger.sync.error("Upload task failed: \(error.localizedDescription)")
            return
        }

        guard let response = task.response as? HTTPURLResponse else {
            Logger.sync.error("Invalid response received")
            return
        }

        switch response.statusCode {
        case 200...299:
            Logger.sync.info("Upload success (\(response.statusCode)): \(fileURL.lastPathComponent)")
            Task {
                await LocalCacheManager.shared.deleteFiles(at: [fileURL])
            }

        case 400...499:
            Logger.sync.error("Upload rejected by server (\(response.statusCode)). Deleting file: \(fileURL.lastPathComponent)")
            Task {
                await LocalCacheManager.shared.deleteFiles(at: [fileURL])
            }

        default:
            Logger.sync.error("Server error (\(response.statusCode)). Keeping file for retry.")
        }
    }
}
