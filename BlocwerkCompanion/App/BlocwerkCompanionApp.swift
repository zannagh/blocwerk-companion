import SwiftUI

@main
struct BlocwerkCompanionApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings = AppSettings()
    @State private var instances: InstanceStore
    @State private var capture = CaptureController()
    @State private var joinWall = JoinWallModel()
    @State private var demoWall = DebugLaunch.makeDemoWallReader()
    @State private var appLinks = AppLinkModel()
    @State private var uploads: UploadCenter
    @State private var scanUploads: ScanUploadCenter
    @State private var moderation = ModerationStore()
    @State private var appLock: AppLock

    init() {
        DebugLaunch.forgetInstancesIfFreshInstall()
        let instances = InstanceStore()
        instances.auth.beforeSignOut = { client, instance in
            await PushCenter.shared.unregister(client: client, instance: instance)
        }
        let uploads = UploadCenter(seed: DebugLaunch.uploadSamples)
        instances.auth.onSignedOut = { leaving, instance in
            uploads.signOut(leaving.marks, of: WallCaches.partition(for: instance))
        }
        let appLock = DebugLaunch.makeAppLock()
        _instances = State(initialValue: instances)
        _uploads = State(initialValue: uploads)
        DebugLaunch.writeScanSamples(instance: instances.active)
        _scanUploads = State(initialValue: ScanUploadCenter())
        _appLock = State(initialValue: appLock)
        HealthWeightMemory().moveOld()
        // Before launching ends, so that a launch caused by a new workout in Health gets it.
        HealthKitWorkoutObserver.shared.start(HealthBackgroundCheck(saver: .shared) {
            await HealthBackgroundService.current(instances, appLock)
        })
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(instances)
                .environment(instances.auth)
                .environment(capture)
                .environment(joinWall)
                .environment(demoWall)
                .environment(appLinks)
                .environment(uploads)
                .environment(scanUploads)
                .environment(moderation)
                .environment(appLock)
                // A scan the app ended while recording is finalised at launch, off the main
                // actor; open recordings are never touched (`OpenPackages`).
                .task {
                    await ScanStorageSetup.run()
                    _ = await PackageRecovery().recoverAll()
                }
        }
    }
}
