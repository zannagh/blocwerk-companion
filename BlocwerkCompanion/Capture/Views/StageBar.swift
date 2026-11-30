import SwiftUI

/// Over the camera while recording: the stage (four bars), what to do in it, how far the wall
/// is (the outline found in the far pass, the green share after), and Skip and How to scan.
struct StageBar: View {
    let coverage: CoverageDisplay
    let isMock: Bool
    let onSkip: () -> Void

    @State private var showsGuide = false

    private var status: StageStatus {
        coverage.stage
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            StageDots(status: status)
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                Text(status.isComplete ? "Done" : "\(status.stage.number) · \(status.stage.title)")
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                Spacer(minLength: 0)
                if status.stage != .farPass || status.isComplete {
                    Text(coverage.summary.greenFraction, format: .percent.precision(.fractionLength(0)))
                        .bwFont(.itemName)
                        .monospacedDigit()
                        .foregroundStyle(.bwSuccessText)
                        .contentTransition(.numericText())
                    Text(isMock ? "green (mock)" : "green")
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            Text(status.instruction)
                .bwFont(.caption)
                .foregroundStyle(.bwText)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: BWSpace.m) {
                MappingLabel(area: status.mappedArea, isMapping: status.isMapping)
                Spacer(minLength: 0)
                Button("How to scan", systemImage: "questionmark.circle") { showsGuide = true }
                    .labelStyle(.iconOnly)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                if status.canSkip {
                    Button("Skip", systemImage: "forward.end") { onSkip() }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
        .padding(.horizontal, BWSpace.xl)
        .padding(.vertical, BWSpace.l)
        .frame(maxWidth: 480)
        .bwHUDPanel()
        .sheet(isPresented: $showsGuide) {
            ScanGuidePage(isBeforeScan: false) { showsGuide = false }
        }
    }
}
