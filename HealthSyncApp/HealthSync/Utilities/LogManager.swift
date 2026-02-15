import Foundation
import os

/// 管理日志文件的写入与读取
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
public actor LogManager {
    public static let shared = LogManager()

    private let logFileURL: URL
    private let dateFormatter: DateFormatter

    private init() {
        // 将日志保存在 Documents 目录下的 app.log
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.logFileURL = documents.appendingPathComponent("app.log")

        self.dateFormatter = DateFormatter()
        self.dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"

        // 如果文件过大(>5MB)，异步重置文件
        Task {
            await self.checkFileSize()
        }
    }

    private func checkFileSize() {
        do {
            let attr = try FileManager.default.attributesOfItem(atPath: logFileURL.path)
            if let size = attr[.size] as? UInt64, size > 5 * 1024 * 1024 {
                try FileManager.default.removeItem(at: logFileURL)
            }
        } catch {
            // 文件不存在或其他错误，忽略
        }
    }

    public func write(_ message: String, level: String = "INFO", category: String = "General") {
        let timestamp = dateFormatter.string(from: Date())
        let logEntry = "[\(timestamp)] [\(level)] [\(category)] \(message)\n"

        guard let data = logEntry.data(using: .utf8) else { return }

        if FileManager.default.fileExists(atPath: logFileURL.path) {
            if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
                fileHandle.seekToEndOfFile()
                fileHandle.write(data)
                try? fileHandle.close()
            }
        } else {
            try? data.write(to: logFileURL)
        }
    }

    public func getLogs() -> String {
        do {
            return try String(contentsOf: logFileURL, encoding: .utf8)
        } catch {
            return "No logs available or unable to read log file."
        }
    }

    public func clearLogs() {
        try? FileManager.default.removeItem(at: logFileURL)
    }
}
