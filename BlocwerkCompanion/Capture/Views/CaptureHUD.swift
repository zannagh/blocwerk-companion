import SwiftUI

struct CaptureHUD: View {
    @Environment(CaptureController.self) private var controller

    private var notices: [String] {
        [
            controller.errorMessage, controller.lockWarning,
            controller.thermal.warning, controller.trackingHint,
        ].compactMap(\.self)
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(notices, id: \.self) { notice in
                Text(notice)
                    .font(.callout)
                    .multilineTextAlignment(.center)
            }
            if controller.phase == .idle {
                Text("Aim at the wall before recording: exposure, white balance and focus lock.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
            CaptureStatsView(stats: controller.stats)
            if let storage = controller.storage {
                StorageStatusView(status: storage, isIdle: controller.phase == .idle)
            }
            HStack(spacing: 16) {
                RecordButton()
                if controller.phase == .idle, let package = controller.lastPackage {
                    SharePackageButton(package: package)
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding()
        .frame(maxWidth: 480)
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 20))
        .padding()
    }
}
