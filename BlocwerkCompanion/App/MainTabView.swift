import SwiftUI

struct MainTabView: View {
    @State private var selection = AppTab.capture

    var body: some View {
        TabView(selection: $selection) {
            Tab("Capture", systemImage: "camera.metering.matrix", value: AppTab.capture) {
                CaptureScreen(isSelected: selection == .capture)
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
    }
}
