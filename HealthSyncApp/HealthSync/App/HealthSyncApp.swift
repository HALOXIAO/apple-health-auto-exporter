import SwiftUI
import HealthSyncCore

/// HealthSync 主视图容器
/// 用于集成到其他 iOS App 中
public struct HealthSyncMainView: View {
    // 使用 Coordinator 作为单一数据源
    @StateObject private var coordinator = HealthSyncCoordinator.shared

    public init() {}

    public var body: some View {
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

// MARK: - Preview

#Preview {
    HealthSyncMainView()
}
