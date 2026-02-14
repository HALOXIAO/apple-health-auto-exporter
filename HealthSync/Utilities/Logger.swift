import Foundation
import os

/// 日志工具类
/// 封装 os.Logger，提供统一的日志接口
public enum Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.healthsync"

    public static let sync = os.Logger(subsystem: subsystem, category: "Sync")
    public static let ui = os.Logger(subsystem: subsystem, category: "UI")
    public static let healthKit = os.Logger(subsystem: subsystem, category: "HealthKit")
    public static let app = os.Logger(subsystem: subsystem, category: "App")

    // MARK: - Unified Logging Methods

    public static func info(_ message: String, category: os.Logger = Logger.sync, categoryName: String = "Sync") {
        category.info("\(message)")
        Task { await LogManager.shared.write(message, level: "INFO", category: categoryName) }
    }

    public static func error(_ message: String, category: os.Logger = Logger.sync, categoryName: String = "Sync") {
        category.error("\(message)")
        Task { await LogManager.shared.write(message, level: "ERROR", category: categoryName) }
    }

    public static func debug(_ message: String, category: os.Logger = Logger.sync, categoryName: String = "Sync") {
        category.debug("\(message)")
        Task { await LogManager.shared.write(message, level: "DEBUG", category: categoryName) }
    }
}
