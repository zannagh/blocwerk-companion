import SwiftUI

/// The Walls tab's two lists, as the web's switch: gyms, and the reader's own walls.
struct GymSwitch: View {
    @Binding var showsGyms: Bool

    var body: some View {
        Picker("Gyms or my walls", selection: $showsGyms) {
            Text("Gyms").tag(true)
            Text("Home walls").tag(false)
        }
        .pickerStyle(.segmented)
    }
}
