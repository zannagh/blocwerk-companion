import SwiftUI

/// The whole wall scan as one view, for a navigation stack or a tab to show. It runs the camera
/// only while it is on screen, and needs `CaptureController` in the environment.
struct WallCaptureView: View {
    @State private var isVisible = false

    var body: some View {
        CaptureScreen(isSelected: isVisible)
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
            .task { await PackageArchiver.removeStaleArchives() }
    }
}
