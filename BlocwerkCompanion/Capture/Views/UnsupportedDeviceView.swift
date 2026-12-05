import SwiftUI

struct UnsupportedDeviceView: View {
    var body: some View {
        BWPage {
            BWPageTitle("Capture")
            BWEmptyState(
                title: "Needs a LiDAR scanner",
                message: "Wall capture uses the LiDAR scanner, which Pro iPhone and iPad models have.")
        }
        .bwTopBar()
    }
}
