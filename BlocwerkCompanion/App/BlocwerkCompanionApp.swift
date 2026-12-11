import SwiftUI

@main
struct BlocwerkCompanionApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings = AppSettings()
    @State private var instances: InstanceStore
    @State private var capture = CaptureController()
    @State private var joinWall = JoinWallModel()
    @State private var demoWall = DemoWallReader()
    @State private var appLinks = AppLinkModel()
    @State private var uploads = UploadCenter(seed: DebugLaunch.uploadSamples)
    @State private var scanUploads = ScanUploadCenter()
    @State private var appLock: AppLock

    init() {
        let instances = InstanceStore()
        instances.auth.beforeSignOut = { client, instance in
            await PushCenter.shared.unregister(client: client, instance: instance)
        }
        let appLock = DebugLaunch.makeAppLock()
        _instances = State(initialValue: instances)
        _appLock = State(initialValue: appLock)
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
                .environment(appLock)
                // A scan the app ended while recording is finalised at launch, off the main
                // actor; open recordings are never touched (`OpenPackages`).
                .task {
                    await ScanStorageSetup.run()
                    _ = await PackageRecovery().recoverAll()
                }
                .task {
                    if let instance = DebugLaunch.demoInstance {
                        await demoWall.load(instance: instance)
                    }
                }
        }
    }
}
