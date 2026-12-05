import SwiftUI

@main
struct BlocwerkCompanionApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings = AppSettings()
    @State private var instances = InstanceStore()
    @State private var capture = CaptureController()
    @State private var joinWall = JoinWallModel()
    @State private var uploads = UploadCenter(seed: DebugLaunch.uploadSamples)
    @State private var scanUploads = ScanUploadCenter()
    @State private var appLock = DebugLaunch.makeAppLock()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(instances)
                .environment(instances.auth)
                .environment(capture)
                .environment(joinWall)
                .environment(uploads)
                .environment(scanUploads)
                .environment(appLock)
                // A scan the app ended while recording is finalised at launch, off the main
                // actor; open recordings are never touched (`OpenPackages`).
                .task {
                    // Scans are several GB each: never in the iCloud backup (they live on the instance once uploaded).
                    try? PackageStore().excludeFromBackup()
                    _ = await PackageRecovery().recoverAll()
                }
        }
    }
}
