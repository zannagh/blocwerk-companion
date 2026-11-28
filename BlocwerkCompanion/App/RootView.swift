import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(InstanceStore.self) private var instances
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(UploadCenter.self) private var uploads
    @Environment(AuthStore.self) private var auth

    var body: some View {
        Group {
            if instances.active == nil {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .tint(.bwAccent)
        .onOpenURL {
            joinWall.receive($0, active: instances.active, known: instances.instances, signedIn: auth.state.isSignedIn)
        }
        .onChange(of: settings.appearance, initial: true) { _, appearance in
            appearance.apply()
        }
        .task {
            if let stub = DebugLaunch.authStub {
                instances.auth.useStub(stub, instance: instances.active)
            } else {
                await instances.start()
            }
            // A background upload that ended while the app was away, or was cut short, is settled now.
            if DebugLaunch.uploadSamples.isEmpty {
                await uploads.reconcile()
            }
        }
    }
}
