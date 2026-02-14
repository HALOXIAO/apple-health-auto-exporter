# HealthSync 项目初始化与开发指南

欢迎来到 HealthSync 项目。本指南旨在帮助 AI 代理（Agent）和人类开发者快速上手并遵循最佳实践。

## 1. 团队与角色
我们已初始化了一个专家团队 `health-sync-explorers` 来辅助开发：
- **UX Agent**: 负责用户体验、引导流程与隐私透明度设计。
- **Technical Architect Agent**: 负责 iOS 后台任务调度、数据一致性与性能优化。
- **Devil's Advocate Agent**: 负责风险评估、边界测试与安全审查。

详细报告请见 `docs/` 目录：
- [UX 审查报告](UX_Review.md)
- [架构设计文档](Architecture_Design.md)
- [风险评估报告](Risk_Assessment.md)

## 2. 开发环境 Hooks 配置
为了确保代码质量与提交规范，建议配置以下 Claude Code Hooks (需用户在本地配置):

### 推荐的 Hooks 策略
由于本项目涉及敏感的健康数据与后台任务，建议在以下阶段进行自动化检查：

1.  **Pre-Commit (提交前)**:
    -   **SwiftLint**: 强制执行代码风格检查。
    -   **Unit Tests**: 运行 `xcodebuild test` 确保核心逻辑（如序列化、锚点更新）未被破坏。
    -   **指令**: `/run_tests` (自定义 Skill)

2.  **Post-Merge (合并后)**:
    -   **Doc Update**: 检查 `CLAUDE.md` 或 `docs/` 是否需要更新。

### 如何配置
虽然 Claude Code 自动管理环境，但您可以定义 alias 或 skill 来简化操作。建议在 `.claude/config.json` (如果存在) 或作为 Skill 添加：

```json
{
  "skills": {
    "lint": {
      "description": "Run SwiftLint on the codebase",
      "command": "swiftlint"
    },
    "test": {
      "description": "Run iOS unit tests",
      "command": "xcodebuild test -scheme HealthSync -destination 'platform=iOS Simulator,name=iPhone 15'"
    }
  }
}
```

## 3. 下一步开发计划 (Roadmap)

根据专家团队的建议，接下来的优先任务是：

### Phase 1: 基础架构 (Architecture)
- [ ] 实现 `HealthSyncCoordinator` (单例协调器)。
- [ ] 实现 `LocalCacheManager` (原子化文件写入)。
- [ ] 完善 `HealthKitManager` 的 ObserverQuery 逻辑。

### Phase 2: 用户体验 (UX)
- [ ] 重构 `ContentView`，添加 Onboarding 引导页。
- [ ] 设计 Dashboard，展示今日同步数据与状态。
- [ ] 优化 Widget，显示真实同步数据。

### Phase 3: 健壮性与安全 (Robustness)
- [ ] 实现后台任务的 Expiration Handler。
- [ ] 添加内存使用限制与分批查询逻辑 (防止 OOM)。
- [ ] 完善日志记录 (`Logger`) 以排查后台唤醒失败问题。

## 4. 常用命令
- **构建项目**: `xcodebuild -scheme HealthSync -destination 'platform=iOS Simulator,name=iPhone 15'`
- **运行测试**: `xcodebuild test -scheme HealthSync`
- **模拟后台刷新**:
  ```bash
  e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.yourcompany.healthsync.refresh"]
  ```

---
*文档生成于 2026-02-11 由 HealthSync Initializer Agent*
