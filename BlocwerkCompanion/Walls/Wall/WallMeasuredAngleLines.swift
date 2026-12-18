import SwiftUI

/// The measured wall angle under the counts, for everyone who sees the wall. Read-only; nothing without a scan.
struct WallMeasuredAngleLines: View {
    let wall: WallDocument

    var body: some View {
        let lines = WallMeasuredAngles.lines(for: wall)
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                ForEach(lines, id: \.self) { line in
                    Text(line)
                }
            }
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}
