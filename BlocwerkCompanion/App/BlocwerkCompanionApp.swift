import SwiftUI

@main
struct BlocwerkCompanionApp: App {
    @State private var settings = AppSettings()
    @State private var instances = InstanceStore()
    @State private var capture = CaptureController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(instances)
                .environment(instances.auth)
                .environment(capture)
        }
    }
}
