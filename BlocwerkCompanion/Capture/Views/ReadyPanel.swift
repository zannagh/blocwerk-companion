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
            Text("The blue tint is what counts as wall. It turns green as you film it.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
            ScanSteps()
            Button("Record", systemImage: "record.circle") { driver.perform(.record) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!driver.canRecord)
            ReferenceLine(coverage: driver.coverage)
        }
    }
}
