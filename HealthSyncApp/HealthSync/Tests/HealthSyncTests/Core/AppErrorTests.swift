import XCTest
@testable import HealthSyncCore

/// AppError 单元测试
/// 测试应用错误类型和本地化描述
final class AppErrorTests: XCTestCase {

    // MARK: - Error Description Tests

    /// 测试健康授权拒绝错误描述
    func testHealthKitAuthorizationDeniedDescription() {
        let error = AppError.healthKitAuthorizationDenied

        XCTAssertEqual(error.errorDescription, "无法访问健康数据")
        // 使用 contains 避免全角引号解析问题
        XCTAssertTrue(error.recoverySuggestion?.contains("设置") ?? false)
        XCTAssertTrue(error.recoverySuggestion?.contains("隐私") ?? false)
        XCTAssertTrue(error.recoverySuggestion?.contains("健康") ?? false)
    }

    /// 测试健康数据不可用错误描述
    func testHealthKitDataUnavailableDescription() {
        let error = AppError.healthKitDataUnavailable

        XCTAssertEqual(error.errorDescription, "暂无健康数据")
        XCTAssertEqual(error.recoverySuggestion, "请稍后再试，或检查健康 App 中是否有数据。")
    }

    /// 测试网络不可用错误描述
    func testNetworkUnavailableDescription() {
        let error = AppError.networkUnavailable

        XCTAssertEqual(error.errorDescription, "网络连接不可用")
        XCTAssertEqual(error.recoverySuggestion, "请检查您的网络连接。")
    }

    /// 测试服务器错误描述
    func testServerErrorDescription() {
        let errorMessage = "Internal Server Error"
        let error = AppError.serverError(errorMessage)

        XCTAssertEqual(error.errorDescription, "服务器错误: \(errorMessage)")
        XCTAssertEqual(error.recoverySuggestion, "请稍后重试。")
    }

    /// 测试未知错误描述
    func testUnknownErrorDescription() {
        let underlyingError = NSError(domain: "TestDomain", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Test error"
        ])
        let error = AppError.unknown(underlyingError)

        XCTAssertTrue(error.errorDescription?.contains("发生未知错误") ?? false)
        XCTAssertEqual(error.recoverySuggestion, "请尝试重新启动应用。")
    }

    // MARK: - Action Tests

    /// 测试授权拒绝错误的操作
    func testHealthKitAuthorizationDeniedAction() {
        let error = AppError.healthKitAuthorizationDenied

        XCTAssertEqual(error.action, .openSettings)
    }

    /// 测试数据不可用错误的操作
    func testHealthKitDataUnavailableAction() {
        let error = AppError.healthKitDataUnavailable

        XCTAssertEqual(error.action, .retry)
    }

    /// 测试网络错误的重试操作
    func testNetworkUnavailableAction() {
        let error = AppError.networkUnavailable

        XCTAssertEqual(error.action, .retry)
    }

    /// 测试服务器错误的重试操作
    func testServerErrorAction() {
        let error = AppError.serverError("500")

        XCTAssertEqual(error.action, .retry)
    }

    /// 测试未知错误的重试操作
    func testUnknownErrorAction() {
        let error = AppError.unknown(NSError(domain: "", code: 0, userInfo: nil))

        XCTAssertEqual(error.action, .retry)
    }
}
