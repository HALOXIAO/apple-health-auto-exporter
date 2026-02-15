import Foundation
import HealthSyncUtilities
import HealthSyncModels

/// 负责数据序列化、文件写入、缓存管理
/// 确保文件在锁屏状态下可访问 (FileProtectionType.completeUntilFirstUserAuthentication)
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
public final class LocalCacheManager: @unchecked Sendable {
    public static let shared = LocalCacheManager()

    private let fileManager = FileManager.default
    // Serial queue for file operations to prevent race conditions
    private let queue = DispatchQueue(label: "com.healthsync.localcache", qos: .utility)

    // Directory structure: Library/Caches/HealthSync/Uploads
    private var uploadDirectory: URL? {
        guard let cacheDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            Logger.sync.error("Failed to find Caches directory")
            return nil
        }
        let dir = cacheDir.appendingPathComponent("HealthSync/Uploads", isDirectory: true)
        return dir
    }

    private init() {
        createDirectories()
    }

    /// Ensures the upload directory exists.
    private func createDirectories() {
        guard let url = uploadDirectory else { return }
        queue.async {
            do {
                if !self.fileManager.fileExists(atPath: url.path) {
                    try self.fileManager.createDirectory(at: url, withIntermediateDirectories: true, attributes: [
                        .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
                    ])
                    Logger.sync.info("Created upload directory at \(url.path)")
                }
            } catch {
                Logger.sync.error("Failed to create upload directory: \(error.localizedDescription)")
            }
        }
    }

    /// Serializes and writes data to a secure local file.
    /// - Parameter data: The Encodable object (e.g., SyncPayload) to cache.
    /// - Returns: The URL of the saved file.
    public func cacheData<T: Encodable>(_ data: T) async throws -> URL {
        guard let directory = uploadDirectory else {
            throw NSError(domain: "LocalCacheManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Upload directory unavailable"])
        }

        // Generate a unique filename: payload_{timestamp}_{uuid}.json
        let filename = "payload_\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString).json"
        let fileURL = directory.appendingPathComponent(filename)

        return try await withCheckedThrowingContinuation { continuation in
            queue.async {
                do {
                    let encoder = JSONEncoder()
                    encoder.outputFormatting = .prettyPrinted // Easier for debugging
                    encoder.dateEncodingStrategy = .iso8601

                    let jsonData = try encoder.encode(data)

                    // Critical: Write with FileProtection
                    try jsonData.write(to: fileURL, options: [.atomic])
                    // Set file protection after writing
                    try self.fileManager.setAttributes([
                        .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
                    ], ofItemAtPath: fileURL.path)

                    Logger.sync.info("Cached data to \(filename) (\(jsonData.count) bytes)")
                    continuation.resume(returning: fileURL)
                } catch {
                    Logger.sync.error("Failed to cache data: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Retrieves all pending files from the upload directory.
    /// - Returns: An array of file URLs sorted by creation date (oldest first).
    public func getPendingFiles() async -> [URL] {
        guard let directory = uploadDirectory else { return [] }

        return await withCheckedContinuation { continuation in
            queue.async {
                do {
                    let fileURLs = try self.fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.creationDateKey], options: .skipsHiddenFiles)

                    // Sort by creation date (FIFO)
                    let sortedFiles = fileURLs.sorted { url1, url2 in
                        let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                        let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                        return date1 < date2
                    }

                    continuation.resume(returning: sortedFiles)
                } catch {
                    Logger.sync.error("Failed to list pending files: \(error.localizedDescription)")
                    continuation.resume(returning: [])
                }
            }
        }
    }

    /// Removes a file from the cache (e.g., after successful upload).
    public func removeFile(at url: URL) async {
        await withCheckedContinuation { continuation in
            queue.async {
                do {
                    if self.fileManager.fileExists(atPath: url.path) {
                        try self.fileManager.removeItem(at: url)
                        Logger.sync.debug("Removed cached file: \(url.lastPathComponent)")
                    }
                } catch {
                    Logger.sync.error("Failed to remove file \(url.lastPathComponent): \(error.localizedDescription)")
                }
                continuation.resume()
            }
        }
    }

    /// Batch delete files
    public func deleteFiles(at urls: [URL]) async {
        for url in urls {
            await removeFile(at: url)
        }
    }

    /// Prunes files older than a certain threshold to prevent storage bloat.
    /// Default: 7 days.
    public func pruneOldFiles(olderThan days: Int = 7) async {
        guard let directory = uploadDirectory else { return }

        await withCheckedContinuation { continuation in
            queue.async {
                do {
                    let fileURLs = try self.fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.creationDateKey], options: .skipsHiddenFiles)
                    let thresholdDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()

                    for url in fileURLs {
                        if let creationDate = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate), creationDate < thresholdDate {
                            try self.fileManager.removeItem(at: url)
                            Logger.sync.info("Pruned old file: \(url.lastPathComponent)")
                        }
                    }
                } catch {
                    Logger.sync.error("Failed to prune old files: \(error.localizedDescription)")
                }
                continuation.resume()
            }
        }
    }
}
