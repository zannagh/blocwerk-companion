import SwiftUI

struct UnsupportedDeviceView: View {
    var body: some View {
        ContentUnavailableView(
            "Needs a LiDAR iPhone",
            systemImage: "sensor.tag.radiowaves.forward",
            description: Text("Wall capture uses the LiDAR scanner, which Pro iPhone models have."))
    }
}
