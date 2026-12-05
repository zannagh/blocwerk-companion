import SwiftUI

/// Before recording: nothing to set up, just aim and record.
struct ReadyPanel: View {
    let driver: any CaptureDriving

    @State private var showsGuide = false

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            Text("Point the camera at the wall and record.")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.center)
            Text("The blue tint is what counts as wall. It turns green as you film it close up.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
            ScanSteps()
            Button("How to scan", systemImage: "questionmark.circle") { showsGuide = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            Button("Record", systemImage: "record.circle") { driver.perform(.record) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!driver.canRecord)
            ReferenceLine(coverage: driver.coverage)
        }
        .sheet(isPresented: $showsGuide) {
            ScanGuidePage(isBeforeScan: false) { showsGuide = false }
        }
    }
}
