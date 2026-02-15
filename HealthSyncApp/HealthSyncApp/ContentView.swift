import SwiftUI
import HealthSyncCore
import HealthSyncConfig
import HealthSyncModels

struct ContentView: View {
    @StateObject private var coordinator = HealthSyncCoordinator.shared
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // 状态卡片
                statusCard

                // 操作按钮
                actionButtons

                Spacer()

                // 同步统计
                statisticsView
            }
            .padding()
            .navigationTitle("HealthSync")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .task {
                await coordinator.start()
            }
        }
    }

    // MARK: - Status Card

    @ViewBuilder
    private var statusCard: some View {
        VStack(spacing: 12) {
            // 授权状态
            HStack {
                Image(systemName: authStatusIcon)
                    .foregroundStyle(authStatusColor)
                Text("授权状态")
                Spacer()
                Text(authStatusText)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // 同步状态
            HStack {
                if coordinator.isSyncing {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("正在同步...")
                } else {
                    Image(systemName: "checkmark.circle")
                        .foregroundStyle(.green)
                    Text("就绪")
                }
                Spacer()
                if let lastSync = coordinator.lastSyncDate {
                    Text(lastSync, style: .relative)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            if coordinator.authStatus != .authorized {
                Button {
                    Task {
                        await coordinator.requestPermissions()
                    }
                } label: {
                    Label("请求健康数据权限", systemImage: "heart.text.square")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            Button {
                Task {
                    await coordinator.startSync()
                }
            } label: {
                Label("立即同步", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(coordinator.isSyncing)
        }
    }

    // MARK: - Statistics View

    private var statisticsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("同步统计")
                .font(.headline)

            HStack {
                Text("待上传文件")
                Spacer()
                Text("\(coordinator.syncStatistics.pendingUploadCount)")
                    .foregroundStyle(.secondary)
            }

            if let error = coordinator.syncStatistics.lastError {
                HStack {
                    Text("最后错误")
                        .foregroundStyle(.red)
                    Spacer()
                    Text(error)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .font(.subheadline)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private var authStatusIcon: String {
        switch coordinator.authStatus {
        case .authorized:
            return "checkmark.shield"
        case .sharingDenied:
            return "xmark.shield"
        case .mixed:
            return "exclamationmark.shield"
        case .notDetermined:
            return "questionmark.shield"
        }
    }

    private var authStatusColor: Color {
        switch coordinator.authStatus {
        case .authorized:
            return .green
        case .sharingDenied:
            return .red
        case .mixed:
            return .orange
        case .notDetermined:
            return .gray
        }
    }

    private var authStatusText: String {
        switch coordinator.authStatus {
        case .authorized:
            return "已授权"
        case .sharingDenied:
            return "已拒绝"
        case .mixed:
            return "部分授权"
        case .notDetermined:
            return "未确定"
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("服务器配置") {
                    LabeledContent("服务器地址") {
                        Text(SyncConfiguration.defaultServerURL.absoluteString)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("同步配置") {
                    LabeledContent("最小同步间隔") {
                        Text("\(Int(SyncConfiguration.minSyncInterval)) 秒")
                    }
                    LabeledContent("单次查询限制") {
                        Text("\(SyncConfiguration.anchorQueryBatchSize) 条")
                    }
                }

                Section("存储配置") {
                    LabeledContent("待上传文件保留") {
                        Text("\(SyncConfiguration.pendingFileExpirationDays) 天")
                    }
                    LabeledContent("归档文件保留") {
                        Text("\(SyncConfiguration.archiveRetentionDays) 天")
                    }
                }

                Section("关于") {
                    LabeledContent("版本") {
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    ContentView()
}
