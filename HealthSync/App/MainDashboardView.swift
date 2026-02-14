import SwiftUI
import HealthSyncCore

struct MainDashboardView: View {
    @EnvironmentObject var coordinator: HealthSyncCoordinator

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Status Header
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Status")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack {
                                Circle()
                                    .fill(coordinator.isSyncing ? Color.green : Color.secondary)
                                    .frame(width: 8, height: 8)
                                Text(coordinator.isSyncing ? "Syncing..." : "Idle")
                                    .font(.headline)
                            }
                        }
                        Spacer()
                        Image(systemName: "heart.fill")
                            .font(.title)
                            .foregroundStyle(.pink)
                            .symbolEffect(.pulse, isActive: coordinator.isSyncing)
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(12)

                    // Stats Cards
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        StatCard(title: "Last Sync", value: coordinator.lastSyncDate?.formatted(date: .abbreviated, time: .shortened) ?? "Never")
                        StatCard(title: "Errors", value: coordinator.lastSyncError != nil ? "1" : "0", isError: coordinator.lastSyncError != nil)
                    }

                    if let error = coordinator.lastSyncError {
                        Text(error.localizedDescription)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(8)
                    }

                    Spacer()
                        .frame(height: 40)

                    // Action
                    Button(action: {
                        Task {
                            await coordinator.startSync()
                        }
                    }) {
                        Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(coordinator.isSyncing)

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Dashboard")
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    var isError: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(isError ? .red : .primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(12)
    }
}

#Preview {
    MainDashboardView()
        .environmentObject(HealthSyncCoordinator.shared)
}
