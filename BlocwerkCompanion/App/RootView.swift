import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(InstanceStore.self) private var instances
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(UploadCenter.self) private var uploads
    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasStarted = false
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
        .offersAppleLink()
        .onOpenURL {
            joinWall.receive($0, active: instances.active, known: instances.instances, signedIn: auth.state.isSignedIn)
        }
        .onChange(of: settings.appearance, initial: true) { _, appearance in
            appearance.apply()
        }
        // With Face ID on, a missing or rejected key is replaced by Sign in with Apple without asking.
        .onChange(of: settings.usesFaceID, initial: true) { _, on in
            instances.auth.automaticAppleSignIn = on
        }
        .onChange(of: scenePhase) { _, phase in
            appLock.scenePhaseChanged(phase)
        }
        // Nothing of the app shows while it is locked, nor in the app switcher once Face ID is on.
        .overlay {
            if appLock.isLocked || (appLock.isArmed && scenePhase != .active) {
                AppLockView(lock: appLock, asksNow: scenePhase == .active)
            }
        }
        // The keys are read only once the lock is open (a key behind Face ID is read with the check that opened it).
        .task(id: appLock.isLocked) {
            guard !appLock.isLocked, !hasStarted else {
                return
            }
            hasStarted = true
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
