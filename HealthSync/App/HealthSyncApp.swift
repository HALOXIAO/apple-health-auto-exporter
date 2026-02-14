import SwiftUI
import HealthSyncCore

@main
struct HealthSyncApp: App {
    // 使用 Coordinator 作为单一数据源
    @StateObject private var coordinator = HealthSyncCoordinator.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if coordinator.authStatus == .notDetermined {
                    OnboardingView()
                        .environmentObject(coordinator)
                } else {
                    MainDashboardView()
                        .environmentObject(coordinator)
                }
            }
            .task {
                await coordinator.start()
            }
        }
    }
}
