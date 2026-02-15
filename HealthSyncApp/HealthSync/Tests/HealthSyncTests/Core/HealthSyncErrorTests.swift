import XCTest
import HealthKit
@testable import HealthSyncCore

/// HealthSyncError 单元测试
/// 测试同步相关错误类型
@available(iOS 13.0, macOS 13.0, watchOS 6.0, *)
final class HealthSyncErrorTests: XCTestCase {

    /// 测试健康数据不可用错误
    func testHealthDataUnavailableError() {
        let error = HealthSyncError.healthDataUnavailable

        XCTAssertTrue(error.errorDescription?.contains("不支持健康数据") ?? false)
    }

    /// 测试权限拒绝错误（带类型）
    func testPermissionDeniedErrorWithType() {
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let error = HealthSyncError.permissionDenied(stepType)

        let description = error.errorDescription
        XCTAssertNotNil(description)
        XCTAssertTrue(description?.contains("访问被拒绝") ?? false)
        XCTAssertTrue(description?.contains(HKQuantityTypeIdentifier.stepCount.rawValue) ?? false)
    }

    /// 测试权限拒绝错误（无类型）
    func testPermissionDeniedErrorWithoutType() {
        let error = HealthSyncError.permissionDenied(nil)

        let description = error.errorDescription
        XCTAssertNotNil(description)
        XCTAssertTrue(description?.contains("访问被拒绝") ?? false)
        XCTAssertTrue(description?.contains("设置中开启健康数据权限") ?? false)
    }

    /// 测试查询失败错误
    func testQueryFailedError() {
        let underlyingError = NSError(domain: "HealthKit", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Query timeout"
        ])
        let error = HealthSyncError.queryFailed(underlyingError)

        let description = error.errorDescription
        XCTAssertNotNil(description)
        XCTAssertTrue(description?.contains("查询失败") ?? false)
    }

    /// 测试网络不可用错误
    func testNetworkUnavailableError() {
        let error = HealthSyncError.networkUnavailable

        XCTAssertEqual(error.errorDescription, "网络不可用。")
    }

    /// 测试错误符合 LocalizedError 协议
    func testErrorConformsToLocalizedError() {
        let errors: [HealthSyncError] = [
            .healthDataUnavailable,
            .permissionDenied(nil),
            .queryFailed(NSError(domain: "", code: 0, userInfo: nil)),
            .networkUnavailable
        ]

        for error in errors {
            XCTAssertNotNil(error.errorDescription)
        }
    }
}
