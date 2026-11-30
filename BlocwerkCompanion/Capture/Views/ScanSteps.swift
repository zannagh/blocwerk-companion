import SwiftUI

/// The four stages of a scan, one line each, before recording (the same words as the guide).
struct ScanSteps: View {
    static let steps = ScanGuide.stageLines

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                    Text("\(index + 1)")
                        .bwFont(.chip)
                        .monospacedDigit()
                        .foregroundStyle(.bwAccent)
                    Text(step)
                        .bwFont(.caption)
                        .foregroundStyle(.bwText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
