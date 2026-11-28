import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(InstanceStore.self) private var instances
    @Environment(JoinWallModel.self) private var joinWall

    var body: some View {
        Group {
            if instances.active == nil {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .tint(.bwAccent)
        .onOpenURL { joinWall.receive($0) }
        .onChange(of: settings.appearance, initial: true) { _, appearance in
            appearance.apply()
        }
        .task {
            if let stub = DebugLaunch.authStub {
                instances.auth.useStub(stub, instance: instances.active)
            } else {
                await instances.start()
            }
        }
    }
}
