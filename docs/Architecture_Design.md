# HealthSync 核心架构技术评估报告

## 1. 现状评估

经过对 `HealthSync/Core` 及相关目录的代码审查，当前代码库仅处于**初始骨架阶段**。

*   **现有组件**：
    *   `SyncManager`: 仅包含模拟的 `Task.sleep` 逻辑，缺乏真实的 HealthKit 交互和后台任务管理。
    *   `SyncConfiguration`: 定义了必要的常量（如 URL、Task ID），基础配置较为合理。
    *   `SyncModels`: 定义了基础的数据结构。
*   **缺失组件**：
    *   缺少 `CLAUDE.md` 中定义的 `HealthSyncCoordinator`（协调器）、`LocalCacheManager`（本地缓存）、`BackgroundSessionManager`（后台传输）等核心模块。
    *   未实现 `HKObserverQuery` 长期监听与后台唤醒逻辑。
    *   未实现基于文件的本地缓存队列机制。

本报告将基于**事件驱动 + 本地缓存转发**的目标架构，提供详细的技术改进方案。

---

## 2. 核心技术方案详解

### 2.1 后台保活策略 (Background Keep-Alive)

iOS 对后台运行有严格的时间限制（通常 30 秒）。为了最大化同步频率，必须结合 **HealthKit 被动唤醒** 与 **系统后台任务**。

**策略组合：**

1.  **高频触发 (HKObserverQuery)**:
    *   **机制**: 使用 `enableBackgroundDelivery(for:frequency:)` 注册对关键数据类型（如步数、心率）的监听。
    *   **行为**: 当 HealthKit 数据库发生变化时，系统在后台唤醒 App。
    *   **处理**: 收到回调后，立即申请 `UIApplication.beginBackgroundTask`，执行“查询 -> 写入文件 -> 提交上传任务”流程，然后迅速结束任务 (`endBackgroundTask`)。不要在此时等待网络响应。

2.  **兜底保障 (BGTaskScheduler)**:
    *   **BGAppRefreshTask**: 注册 `com.yourcompany.healthsync.refresh`。用于处理在此前唤醒中可能失败的任务，或在系统空闲时进行低功耗同步。
    *   **BGProcessingTask**: 注册 `com.yourcompany.healthsync.processing`。用于夜间充电时的大批量历史数据同步（需设置 `requiresExternalPower = true`）。

**防抖动 (Debounce) 伪代码**:
为了防止 Observer 和 Widget 刷新同时触发导致资源浪费，需引入协调机制。

```swift
// HealthSyncCoordinator.swift (伪代码)

func handleTrigger(source: TriggerSource) {
    let now = Date()
    // 检查距离上次同步的时间
    guard now.timeIntervalSince(lastSyncTime) > SyncConfiguration.minSyncInterval else {
        Logger.info("Sync debounced")
        return
    }

    Task {
        await performSyncPipeline()
        lastSyncTime = now
    }
}
```

### 2.2 数据一致性与锚点管理 (Data Consistency)

**核心挑战**: 防止 App 在查询后、上传前崩溃导致的数据丢失或重复。

**推荐流程: "Write-Ahead Logging" (预写式日志)**

我们将“本地文件”视为传输队列。只有文件写入成功，才移动锚点。

1.  **原子化查询与写入**:
    *   读取 `UserDefaults` 中的 `currentAnchor`。
    *   执行 `HKAnchoredObjectQuery` 获取 `newSamples` 和 `newAnchor`。
    *   **关键步骤**: 将 `newSamples` 序列化并写入本地临时目录（文件名包含 UUID）。
    *   **关键步骤**: 写入成功后，立即更新 `UserDefaults` 中的 `currentAnchor` 为 `newAnchor`。
    *   *此时，即便后续上传失败，数据已安全保存在本地文件中，且 HealthKit 锚点已推进，下次不会重复查询。*

2.  **后台传输队列**:
    *   将生成的本地文件移动到“待上传目录”。
    *   调用 `BackgroundSessionManager` 创建后台上传任务 (`uploadTask(with:fromFile:)`)。
    *   如果上传成功（在 `urlSession(_:task:didCompleteWithError:)` 中回调），删除本地文件。
    *   如果失败，文件保留，等待下一次后台任务重试。

### 2.3 性能与功耗优化 (Performance & Power)

1.  **文件序列化**:
    *   **方案**: 使用 `JSONEncoder`。对于移动端健康数据，JSON 的体积开销通常可接受且利于调试。
    *   **优化**: 设置 `outputFormatting = [.sortedKeys]` (仅调试用) 或默认以减少体积。
    *   **分批**: 严格遵守 `SyncConfiguration.anchorQueryBatchSize` (如 1000 条)，避免一次性加载过多数据导致 OOM (内存溢出)。

2.  **网络功耗**:
    *   **后台会话**: 必须使用 `URLSessionConfiguration.background(withIdentifier: ...)`。
    *   **Discretionary**: 设置 `task.isDiscretionary = true`（针对非紧急数据），允许系统在电量充足/Wi-Fi 环境下才传输。
    *   **压缩**: 在写入文件前使用 GZip 压缩数据流（需服务端支持），显著减少流量。

3.  **文件保护等级**:
    *   写入文件时必须设置 `.completeUntilFirstUserAuthentication` 属性。
    *   **原因**: HealthKit 后台唤醒经常发生在设备锁屏期间。默认的文件保护可能导致 App 无法写入数据而崩溃。

---

## 3. 建议的架构实现细节

建议立即着手实现以下核心类：

### 3.1 HealthSyncCoordinator (单例)
*   **职责**: 监听应用生命周期，注册 `BGTask`，接收 `HealthKitManager` 的回调。
*   **状态管理**: 维护 `isSyncing` 状态锁。

### 3.2 LocalCacheManager
*   **职责**: 管理本地文件队列。
*   **API 建议**:
    ```swift
    func stageData(_ data: Data) throws -> URL // 写入待上传区
    func pendingFiles() -> [URL] // 获取所有待上传文件
    func removeFile(at url: URL) // 上传成功后清理
    func pruneOldFiles() // 清理超过7天的过期文件
    ```

### 3.3 HealthKitManager
*   **职责**: 封装 `HKHealthStore`。
*   **改进**:
    *   实现 `startObserving(for types: Set<HKSampleType>)`。
    *   实现 `fetchChanges(completion: (Result<([sample], newAnchor), Error>) -> Void)`。

### 3.4 BackgroundSessionManager
*   **职责**: 封装 `URLSession` 代理。
*   **关键点**: 实现 `urlSessionDidFinishEvents(forBackgroundURLSession:)` 以通知系统后台传输完成，防止应用被强杀。
