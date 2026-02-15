import Foundation
@testable import HealthSyncCore
@testable import HealthSyncModels

/// Mock Local Cache Manager
/// 用于测试中模拟本地缓存行为
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
final class MockLocalCacheManager: @unchecked Sendable {

    // MARK: - Mock State

    /// 模拟的缓存文件列表
    var mockPendingFiles: [URL] = []

    /// 模拟的缓存错误
    var mockCacheError: Error?

    /// 缓存操作记录
    var cachedPayloads: [SyncPayload] = []

    /// 删除的文件列表
    var deletedFiles: [URL] = []

    /// 是否调用了 cacheData
    var didCallCacheData = false

    /// 是否调用了 getPendingFiles
    var didCallGetPendingFiles = false

    /// 是否调用了 pruneOldFiles
    var didCallPruneOldFiles = false

    // MARK: - Mock Methods

    /// 模拟缓存数据
    public func cacheData<T: Encodable>(_ data: T) async throws -> URL {
        didCallCacheData = true

        if let error = mockCacheError {
            throw error
        }

        // 记录缓存的 payload
        if let payload = data as? SyncPayload {
            cachedPayloads.append(payload)
        }

        // 创建模拟文件 URL
        let filename = "payload_\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString).json"
        let fileURL = URL(fileURLWithPath: "/tmp/mock_cache/\(filename)")

        // 添加到待处理列表
        mockPendingFiles.append(fileURL)

        return fileURL
    }

    /// 模拟获取待处理文件
    public func getPendingFiles() async -> [URL] {
        didCallGetPendingFiles = true
        return mockPendingFiles.sorted { url1, url2 in
            url1.path < url2.path
        }
    }

    /// 模拟删除文件
    public func removeFile(at url: URL) async {
        mockPendingFiles.removeAll { $0 == url }
        deletedFiles.append(url)
    }

    /// 模拟批量删除文件
    public func deleteFiles(at urls: [URL]) async {
        for url in urls {
            await removeFile(at: url)
        }
    }

    /// 模拟清理旧文件
    public func pruneOldFiles(olderThan days: Int = 7) async {
        didCallPruneOldFiles = true
        // 在测试中简化实现
    }

    // MARK: - Test Helpers

    /// 重置所有模拟状态
    func reset() {
        mockPendingFiles = []
        mockCacheError = nil
        cachedPayloads = []
        deletedFiles = []
        didCallCacheData = false
        didCallGetPendingFiles = false
        didCallPruneOldFiles = false
    }

    /// 设置模拟的待处理文件
    func setMockPendingFiles(_ urls: [URL]) {
        mockPendingFiles = urls
    }
}
