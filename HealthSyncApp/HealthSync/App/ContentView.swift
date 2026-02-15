import SwiftUI
import HealthSyncCore

struct ContentView: View {
    @State private var syncManager = SyncManager()

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "heart.text.square.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .foregroundStyle(.pink)
                .symbolEffect(.pulse, isActive: syncManager.isSyncing)

            Text("Health Sync")
                .font(.largeTitle)
                .bold()

            if let lastSync = syncManager.lastSyncDate {
                VStack(spacing: 4) {
                    Text("Last successful sync")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(lastSync.formatted(date: .abbreviated, time: .shortened))
                        .font(.headline)
                }
                .padding(.top, 8)
            }

            Spacer()
                .frame(height: 20)

            if syncManager.isSyncing {
                ProgressView("Syncing...")
                    .controlSize(.large)
            } else {
                Button(action: {
                    Task {
                        await syncManager.performSync()
                    }
                }) {
                    Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(syncManager.isSyncing)
            }

            if let error = syncManager.error {
                VStack(spacing: 8) {
                    Text(error.localizedDescription)
                        .font(.body)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)

                    if let suggestion = error.recoverySuggestion {
                        Text(suggestion)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    switch error.action {
                    case .openSettings:
                        #if os(iOS)
                        Button("打开设置") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        #endif

                    case .retry:
                        Button("重试") {
                            Task {
                                await syncManager.performSync()
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    case .none:
                        EmptyView()
                    }
                }
                .padding()
                #if os(iOS)
                .background(Color(UIColor.secondarySystemBackground))
                #elseif os(macOS)
                .background(Color(NSColor.controlBackgroundColor))
                #endif
                .cornerRadius(12)
                .padding(.top)
            }
        }
        .padding(30)
        // .task {
        //    try? await syncManager.requestAuthorization()
        // }
    }
}

#Preview {
    ContentView()
}
