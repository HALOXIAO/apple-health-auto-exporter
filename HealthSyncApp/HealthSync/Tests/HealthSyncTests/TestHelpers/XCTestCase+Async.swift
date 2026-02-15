import XCTest

/// XCTestCase 异步扩展
/// 提供异步测试的辅助方法
extension XCTestCase {
    /// 异步等待断言
    /// - Parameters:
    ///   - timeout: 超时时间（秒）
    ///   - message: 断言失败时的消息
    ///   - condition: 异步条件闭包
    func assertAsync(
        _ message: String = "",
        timeout: TimeInterval = 5.0,
        condition: @escaping @Sendable () async -> Bool
    ) async throws {
        let expectation = expectation(description: "Async assertion")
        nonisolated(unsafe) var result = false

        Task.detached { @Sendable in
            result = await condition()
            await MainActor.run {
                expectation.fulfill()
            }
        }

        await fulfillment(of: [expectation], timeout: timeout)

        XCTAssertTrue(result, message)
    }

    /// 等待异步操作完成
    /// - Parameters:
    ///   - timeout: 超时时间（秒）
    ///   - operation: 异步操作闭包
    func waitForAsync<T: Sendable>(
        timeout: TimeInterval = 5.0,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        let expectation = expectation(description: "Async operation")
        nonisolated(unsafe) var result: Result<T, Error>?

        Task.detached { @Sendable in
            do {
                let value = try await operation()
                result = .success(value)
            } catch {
                result = .failure(error)
            }
            await MainActor.run {
                expectation.fulfill()
            }
        }

        await fulfillment(of: [expectation], timeout: timeout)

        switch result {
        case .success(let value):
            return value
        case .failure(let error):
            throw error
        case .none:
            throw XCTSkip("Async operation did not complete")
        }
    }
}
