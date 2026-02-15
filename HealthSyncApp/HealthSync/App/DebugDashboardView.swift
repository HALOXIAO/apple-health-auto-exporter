import SwiftUI
import HealthSyncCore
import HealthSyncUtilities

struct DebugDashboardView: View {
    @State private var logs: String = "Loading logs..."
    @State private var isRefreshing = false

    var body: some View {
        NavigationView {
            VStack {
                // Action Buttons
                HStack {
                    Button(action: refreshLogs) {
                        Label("Refresh Logs", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)

                    Button(action: clearLogs) {
                        Label("Clear Logs", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
                .padding()

                Divider()

                // Simulation Tools
                HStack {
                    Button("💉 Mock Data") {
                        Logger.info("Simulating data arrival...", categoryName: "Debug")
                    }
                    .buttonStyle(.borderedProminent)

                    Button("⚡️ Trigger BG Task") {
                        Logger.info("Simulating BG Task Launch...", categoryName: "Debug")
                        // 实际集成时调用:
                        // e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"..."]
                        // 注意：真机上无法直接通过代码触发 BGTask，只能通过 Xcode Debugger。
                        // 但我们可以调用实际执行任务的函数来测试逻辑。
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.bottom)

                Text("App Logs")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading)

                // Log Viewer
                ScrollView {
                    Text(logs)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                #if os(iOS)
                .background(Color(UIColor.secondarySystemBackground))
                #elseif os(macOS)
                .background(Color(NSColor.controlBackgroundColor))
                #endif
                .cornerRadius(8)
                .padding()
            }
            .navigationTitle("Debug Dashboard")
            .task {
                refreshLogs()
            }
        }
    }

    private func refreshLogs() {
        Task {
            isRefreshing = true
            logs = await LogManager.shared.getLogs()
            isRefreshing = false
        }
    }

    private func clearLogs() {
        Task {
            await LogManager.shared.clearLogs()
            refreshLogs()
        }
    }
}

#Preview {
    DebugDashboardView()
}
