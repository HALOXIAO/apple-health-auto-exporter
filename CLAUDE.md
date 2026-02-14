# HealthSync - iOS 健康数据静默同步工具

## 核心架构
本项目严格遵循《iPhone 健康数据静默同步技术实现文档》v1.0，采用**事件驱动 + 本地缓存转发**架构。

### 模块职责
- **HealthSync/App**: 应用入口，管理生命周期与后台任务注册
- **HealthSync/Core**:
  - `HealthSyncCoordinator`: 全局协调器（单例），串联所有模块
  - `HealthKitManager`: 负责 HealthKit 权限、Observer 注册、AnchoredQuery 查询
  - `LocalCacheManager`: 负责数据序列化、文件写入（`completeUntilFirstUserAuthentication`）、缓存清理
  - `BackgroundSessionManager`: 托管后台 `URLSession` 上传任务
  - `BackgroundTaskScheduler`: 调度 `BGAppRefresh` 与 `BGProcessing` 任务
- **HealthSync/Models**:
  - `HealthSample`: 通用健康数据模型（Codable）
  - `SyncPayload`: 上传载荷（含设备信息、时间戳）
  - `AnchorStore`: 管理 HealthKit 查询锚点（基于 UserDefaults）
- **HealthSync/Config**:
  - `SyncConfiguration`: 全局常量（URL、App Group ID、任务 ID 等）
  - `HealthDataTypes`: 监听的 HealthKit 类型定义
- **HealthSync/Utilities**: 日志封装 (`Logger`)
- **HealthSync/Widget**:通过 Widget 刷新机制辅助唤醒主 App

## 开发规范

### 语言与环境
- **Swift 5.9+** / **iOS 17.0+**
- **Swift Concurrency**: 全面使用 `async/await`，UI 相关逻辑强制 `@MainActor`
- **SwiftUI**: 使用 `@Observable` 进行状态管理

### 关键技术点
1. **文件保护**: 缓存文件必须使用 `.completeUntilFirstUserAuthentication` 保护等级，确保锁屏可读。
2. **后台上传**: 必须使用 `URLSessionConfiguration.background`，且 `sessionSendsLaunchEvents = true`。
3. **锚点持久化**: 每次查询后必须保存 `HKQueryAnchor`，确保增量同步。
4. **错误处理**:
   - HealthKit 权限被拒不抛错（返回空数据）。
   - 网络 5xx 错误保留文件重试，4xx 错误丢弃文件。
   - 后台任务过期（Expiration Handler）必须立即保存状态并结束。

### 常用命令
- **构建**: `xcodebuild -scheme HealthSync -destination 'platform=iOS Simulator,name=iPhone 15'`
- **测试**: `xcodebuild test -scheme HealthSync`
- **模拟后台刷新**:
  ```bash
  e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.yourcompany.healthsync.refresh"]
  ```

## 目录结构
```
HealthSync/
├── App/ (入口)
├── Core/ (核心逻辑: Coordinator, Managers)
├── Models/ (数据模型)
├── Config/ (配置常量)
├── Utilities/ (日志, 工具)
└── Widget/ (小组件)
```



# Guidelines

YOU MUST FOLLOW THESE GUIDELINES!!!!

- **Language**: Always answer in Chinese (Simplified).
- **Documentation**: All documentation (Markdown files) must be written in Chinese. English technical terms should be kept as is.

# Useful Commands
- **Lint**: `swiftlint` - Check for code style violations
- **Build**: `xcodebuild -scheme HealthSync -destination 'platform=iOS Simulator,name=iPhone 15' build` - Build the app
- **Test**: `xcodebuild test -scheme HealthSync -destination 'platform=iOS Simulator,name=iPhone 15'` - Run unit tests
- **Simulate Background Refresh**:
  ```bash
  e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.yourcompany.healthsync.refresh"]
  ```

# Coding Style
- **Concurrency**: Use `async/await` over closures/delegates where possible.
- **UI**: SwiftUI with `@Observable` (iOS 17+).
- **Error Handling**: Do not throw for expected background failures (e.g. no new data); log and return efficiently.
- **File Access**: Always use atomic writes with `.completeUntilFirstUserAuthentication`.

# Architecture Reference
See `docs/Architecture_Design.md` for the detailed event-driven architecture.



