import SwiftUI

@main
struct BlocwerkCompanionApp: App {
    @State private var settings = AppSettings()
    @State private var capture = CaptureController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(capture)
        }
    }
}
