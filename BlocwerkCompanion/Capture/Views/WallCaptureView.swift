import SwiftUI

/// The whole wall scan as one view, for a navigation stack or a tab to show. It opens on the
/// "How to scan" page and runs the camera only after it, while it is on screen; it needs
/// `CaptureController` in the environment. `-bwSkipScanGuide YES` goes straight to the camera
/// (screenshots, tests).
struct WallCaptureView: View {
    @State private var isVisible = false
    @State private var showsGuide = !UserDefaults.standard.bool(forKey: "bwSkipScanGuide")

    var body: some View {
        Group {
            if showsGuide {
                ScanGuidePage { showsGuide = false }
            } else {
                CaptureScreen(isSelected: isVisible)
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .task { await PackageArchiver.removeStaleArchives() }
    }
}
