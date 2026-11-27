import SwiftUI

/// Before recording: nothing to set up, just aim and record.
struct ReadyPanel: View {
    let driver: any CaptureDriving

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            Text("Point the iPhone at the wall and record.")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.center)
            Text("The wall colours in as you film it. Exposure, white balance and focus lock when recording starts.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
            Button("Record", systemImage: "record.circle") { driver.perform(.record) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!driver.canRecord)
            ReferenceLine(coverage: driver.coverage)
        }
    }
}
