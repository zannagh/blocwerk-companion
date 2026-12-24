import SwiftUI

/// A boulder set on this iPhone that waits to be sent: its name and grade (a circuit's range), dashed, "Waiting to sync".
struct PendingBoulderRow: View {
    let name: String
    let grade: String?

    var body: some View {
        HStack(spacing: BWSpace.l) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                Label("Waiting to sync", systemImage: "arrow.triangle.2.circlepath")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Spacer(minLength: 0)
            if let grade, !grade.isEmpty {
                BWGradePill(grade: grade)
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, BWSpace.xxl)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.lg))
        .overlay {
            RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .accessibilityElement(children: .combine)
    }
}
