import SwiftUI
import HealthSyncCore

struct OnboardingView: View {
    @EnvironmentObject var coordinator: HealthSyncCoordinator
    @State private var currentTab = 0

    var body: some View {
        TabView(selection: $currentTab) {
            // 1. Welcome Screen
            VStack(spacing: 30) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.pink)
                    .padding(.top, 60)

                VStack(spacing: 16) {
                    Text("健康数据，自动同步")
                        .font(.largeTitle)
                        .bold()
                        .multilineTextAlignment(.center)

                    Text("安全地将您的 HealthKit 数据备份到云端。\n无需手动操作，静默后台运行。")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                Spacer()

                Button(action: {
                    withAnimation { currentTab = 1 }
                }) {
                    Text("开始使用")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
            .tag(0)

            // 2. Privacy Primer
            VStack(spacing: 30) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.blue)
                    .padding(.top, 60)

                Text("隐私优先")
                    .font(.title)
                    .bold()

                VStack(alignment: .leading, spacing: 20) {
                    PrivacyRow(icon: "lock", text: "端到端加密：数据仅在您的设备和云端之间传输。")
                    PrivacyRow(icon: "eye", text: "只读权限：我们仅读取新数据，绝不修改您的原始记录。")
                    PrivacyRow(icon: "gearshape", text: "本地处理：数据筛选与格式化均在本地完成。")
                }
                .padding(.horizontal)

                Spacer()

                Button(action: {
                    withAnimation { currentTab = 2 }
                }) {
                    Text("继续")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
            .tag(1)

            // 3. Permission Request
            VStack(spacing: 30) {
                Image(systemName: "figure.walk.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.green)
                    .padding(.top, 60)

                VStack(spacing: 16) {
                    Text("连接健康数据")
                        .font(.title)
                        .bold()

                    Text("点击下方按钮以授权 HealthSync 访问 HealthKit。\n系统将弹出权限确认窗口。")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                Spacer()

                Button(action: {
                    Task {
                        await coordinator.requestPermissions()
                    }
                }) {
                    Text("授权访问")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
            .tag(2)
        }
        #if os(iOS)
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        #endif
    }
}

struct PrivacyRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 24)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(HealthSyncCoordinator.shared)
}
