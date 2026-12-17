import SwiftUI

/// "Report this boulder" at the foot of the boulder page, for a name, rule or photo that breaks the community rules.
/// Only for a reader with an account; the boulder stays on the wall.
struct BoulderReportRow: View {
    let target: ReportTarget

    @Environment(\.moderation) private var moderation

    var body: some View {
        if let moderation {
            Button("Report this boulder", systemImage: "flag") { moderation.report(target) }
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, BWSpace.m)
        }
    }
}
