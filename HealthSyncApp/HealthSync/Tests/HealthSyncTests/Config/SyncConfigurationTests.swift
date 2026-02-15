import XCTest
@testable import HealthSyncConfig

/// SyncConfiguration 单元测试
/// 测试配置常量的正确性和一致性
final class SyncConfigurationTests: XCTestCase {

    /// 测试 App Group ID 格式
    func testAppGroupIdFormat() {
        // App Group ID 应该以 "group." 开头
        XCTAssertTrue(SyncConfiguration.appGroupId.hasPrefix("group."))
    }

    /// 测试服务器 URL 有效
    func testServerURLIsValid() {
        // 服务器 URL 应该是有效的 HTTPS URL
        let url = SyncConfiguration.defaultServerURL

        XCTAssertEqual(url.scheme, "https")
        XCTAssertNotNil(url.host)
    }

    /// 测试后台 Session ID 唯一性
    func testBackgroundSessionIdIsUnique() {
        // Session ID 应该是有效的标识符
        let sessionId = SyncConfiguration.backgroundSessionId

        XCTAssertFalse(sessionId.isEmpty)
        XCTAssertTrue(sessionId.contains("healthsync"))
    }

    /// 测试后台任务 ID 格式
    func testBackgroundTaskIdentifiers() {
        // 任务 ID 应该符合反向域名格式
        let refreshId = SyncConfiguration.bgRefreshTaskId
        let processingId = SyncConfiguration.bgProcessingTaskId

        XCTAssertTrue(refreshId.contains(".refresh"))
        XCTAssertTrue(processingId.contains(".processing"))
    }

    /// 测试同步间隔配置
    func testMinSyncInterval() {
        // 最小同步间隔应该大于 0
        XCTAssertGreaterThan(SyncConfiguration.minSyncInterval, 0)

        // 默认是 120 秒（2 分钟）
        XCTAssertEqual(SyncConfiguration.minSyncInterval, 120)
    }

    /// 测试锚点查询批量大小
    func testAnchorQueryBatchSize() {
        // 批量大小应该合理（防止 OOM）
        XCTAssertGreaterThan(SyncConfiguration.anchorQueryBatchSize, 0)
        XCTAssertLessThanOrEqual(SyncConfiguration.anchorQueryBatchSize, 1000)
    }

    /// 测试文件过期配置
    func testPendingFileExpirationDays() {
        // 过期天数应该大于 0
        XCTAssertGreaterThan(SyncConfiguration.pendingFileExpirationDays, 0)

        // 默认是 7 天
        XCTAssertEqual(SyncConfiguration.pendingFileExpirationDays, 7)
    }

    /// 测试存档保留配置
    func testArchiveRetentionDays() {
        // 保留天数应该大于 0
        XCTAssertGreaterThan(SyncConfiguration.archiveRetentionDays, 0)

        // 默认是 30 天
        XCTAssertEqual(SyncConfiguration.archiveRetentionDays, 30)
    }

    /// 测试配置一致性
    func testConfigurationConsistency() {
        // 存档保留应该比文件过期时间长
        XCTAssertGreaterThan(
            SyncConfiguration.archiveRetentionDays,
            SyncConfiguration.pendingFileExpirationDays
        )
    }
}
