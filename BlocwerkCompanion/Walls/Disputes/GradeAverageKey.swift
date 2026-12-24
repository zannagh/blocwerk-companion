import SwiftUI

/// The key for the two lines of the vote bars, and what an ascent counts as until the setters decide.
struct GradeAverageKey: View {
    let label: String
    /// The reader has climbed this number of laps.
    let isOwn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            line(isDashed: true, "The setter's grade. It counts as one vote.")
            line(isDashed: false, "The average: what an ascent counts as now.")
            Text("Until the setters decide, \(isOwn ? "your" : "an") ascent counts as about \(label).")
                .bwFont(.compactButton)
                .foregroundStyle(.bwText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(isDashed: Bool, _ text: String) -> some View {
        HStack(spacing: BWSpace.m) {
            Path { path in
                path.move(to: CGPoint(x: 2, y: 0))
                path.addLine(to: CGPoint(x: 2, y: 16))
            }
            .stroke(
                isDashed ? Color.bwAccent : .bwTextHeading,
                style: StrokeStyle(lineWidth: isDashed ? 2 : 3, dash: isDashed ? [5, 3] : []))
            .frame(width: 4, height: 16)
            .accessibilityHidden(true)
            Text(text)
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
