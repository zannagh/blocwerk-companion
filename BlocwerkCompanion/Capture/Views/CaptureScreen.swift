import SwiftUI

struct CaptureScreen: View {
    let isSelected: Bool

    @AppStorage(MockScanAvailability.settingKey) private var mockSetting = false
    @State private var showsMock = false

    private var mockEnabled: Bool {
        MockScanAvailability.isEnabled(setting: mockSetting)
    }

    var body: some View {
        if DeviceSupport.isSupported {
            CaptureView(isSelected: isSelected && !showsMock)
                // A bar of its own, so the button does not cover the coverage badge.
                .safeAreaInset(edge: .top) {
                    if mockEnabled {
                        HStack {
                            Spacer()
                            Button("Mock scan", systemImage: "cube.transparent") { showsMock = true }
                                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        }
                        .padding(.horizontal, BWSpace.xxl)
                    }
                }
                .fullScreenCover(isPresented: $showsMock) {
                    MockScanScreen { showsMock = false }
                }
        } else if mockEnabled {
            if isSelected {
                MockScanScreen()
            }
        } else {
            UnsupportedDeviceView()
        }
    }
}
