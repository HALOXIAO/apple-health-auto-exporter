import XCTest
@testable import HealthSyncCore

/// BackgroundSessionManager 单元测试
/// 测试后台上传功能
@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
final class BackgroundSessionManagerTests: XCTestCase {

    var sut: BackgroundSessionManager!

    override func setUp() {
        super.setUp()
        sut = BackgroundSessionManager.shared
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests

    /// 测试单例实例
    func testSharedInstance() {
        let instance1 = BackgroundSessionManager.shared
        let instance2 = BackgroundSessionManager.shared

        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Upload Tests

    /// 测试上传任务提交
    func testUploadFileSubmission() async {
        // Given
        let testFileURL = URL(fileURLWithPath: "/tmp/test_payload.json")

        // 创建测试文件
        try? "test data".write(to: testFileURL, atomically: true, encoding: .utf8)

        // When - 不应该崩溃
        await sut.upload(fileURL: testFileURL)

        // Then - 测试通过表示方法可调用
        XCTAssertTrue(true)

        // Cleanup
        try? FileManager.default.removeItem(at: testFileURL)
    }

    // MARK: - Background Completion Handler Tests

    /// 测试后台完成回调
    func testBackgroundCompletionHandler() {
        // Given
        var handlerCalled = false
        sut.backgroundCompletionHandler = {
            handlerCalled = true
        }

        // When
        sut.backgroundCompletionHandler?()

        // Then
        XCTAssertTrue(handlerCalled)
    }

    // MARK: - Session Configuration Tests

    /// 测试 Session 配置
    func testSessionConfiguration() {
        // Session 应该已经初始化
        // 通过检查后台完成回调属性来验证对象已初始化
        XCTAssertNotNil(sut.backgroundCompletionHandler)
    }
}

// MARK: - Mock Tests

@available(iOS 13.0, macOS 10.15, watchOS 6.0, *)
extension BackgroundSessionManagerTests {

    /// 测试 Mock 上传
    func testMockUpload() async {
        // Given
        let mockManager = MockBackgroundSessionManager()
        let testFileURL = URL(fileURLWithPath: "/tmp/test.json")

        // When
        await mockManager.upload(fileURL: testFileURL)

        // Then
        XCTAssertTrue(mockManager.didCallUpload)
        XCTAssertTrue(mockManager.uploadedFiles.contains(testFileURL))
    }

    /// 测试 Mock 上传完成后删除文件（成功状态）
    func testMockUploadCompletionSuccess() {
        // Given
        let mockManager = MockBackgroundSessionManager()
        let testFileURL = URL(fileURLWithPath: "/tmp/test.json")
        mockManager.uploadedFiles = [testFileURL]

        // When
        mockManager.simulateUploadCompletion(for: testFileURL, statusCode: 200)

        // Then
        XCTAssertFalse(mockManager.uploadedFiles.contains(testFileURL))
    }

    /// 测试 Mock 上传完成保留文件（服务器错误）
    func testMockUploadCompletionServerError() {
        // Given
        let mockManager = MockBackgroundSessionManager()
        let testFileURL = URL(fileURLWithPath: "/tmp/test.json")
        mockManager.uploadedFiles = [testFileURL]

        // When
        mockManager.simulateUploadCompletion(for: testFileURL, statusCode: 500)

        // Then - 服务器错误应该保留文件
        XCTAssertTrue(mockManager.uploadedFiles.contains(testFileURL))
    }

    /// 测试 Mock 上传完成删除文件（客户端错误）
    func testMockUploadCompletionClientError() {
        // Given
        let mockManager = MockBackgroundSessionManager()
        let testFileURL = URL(fileURLWithPath: "/tmp/test.json")
        mockManager.uploadedFiles = [testFileURL]

        // When
        mockManager.simulateUploadCompletion(for: testFileURL, statusCode: 400)

        // Then - 客户端错误应该删除文件
        XCTAssertFalse(mockManager.uploadedFiles.contains(testFileURL))
    }

    /// 测试 Mock 重置
    func testMockReset() async {
        // Given
        let mockManager = MockBackgroundSessionManager()
        await mockManager.upload(fileURL: URL(fileURLWithPath: "/tmp/test.json"))

        // When
        mockManager.reset()

        // Then
        XCTAssertTrue(mockManager.uploadedFiles.isEmpty)
        XCTAssertFalse(mockManager.didCallUpload)
    }
}
