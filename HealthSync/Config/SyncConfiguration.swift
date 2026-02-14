import Foundation

enum SyncConfiguration {
    /// App Group Identifier
    /// Must match the one in Entitlements
    static let appGroupId = "group.com.yourcompany.healthsync"

    /// Server Endpoint for Data Sync
    /// In a real app, this might come from a remote config or build setting
    static let defaultServerURL = URL(string: "https://api.yourcompany.com/v1/health/sync")!

    /// Background URLSession Identifier
    static let backgroundSessionId = "com.yourcompany.healthsync.background"

    /// Background Task Identifiers
    /// Must match Info.plist
    static let bgRefreshTaskId = "com.yourcompany.healthsync.refresh"
    static let bgProcessingTaskId = "com.yourcompany.healthsync.processing"

    /// Sync Debounce Interval (Seconds)
    /// Prevents multiple triggers (Observer + BGTask + Widget) from firing too close together
    static let minSyncInterval: TimeInterval = 120

    /// HealthKit Anchor Query Batch Size
    /// Prevents memory issues when syncing large history
    static let anchorQueryBatchSize = 1000

    /// Pending File Expiration (Days)
    /// Files older than this are discarded if upload keeps failing
    static let pendingFileExpirationDays = 7

    /// Local Archive Retention (Days)
    static let archiveRetentionDays = 30
}
