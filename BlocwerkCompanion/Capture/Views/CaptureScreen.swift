import SwiftUI

struct CaptureScreen: View {
    let isSelected: Bool

    var body: some View {
        if DeviceSupport.isSupported {
            CaptureView(isSelected: isSelected)
        } else {
            UnsupportedDeviceView()
        }
    }
}
