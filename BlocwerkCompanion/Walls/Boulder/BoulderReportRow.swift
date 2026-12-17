import SwiftUI

/// "Report this boulder" at the foot of the boulder page, for a name, rule or photo that breaks the community rules.
/// Only for a reader with an account, and not on a boulder the reader made; the boulder stays on the wall.
struct BoulderReportRow: View {
    let target: ReportTarget
    /// Who made the boulder, from its `boulder-meta`; nil when the instance did not say.
    var createdBy: UUID?

    @Environment(\.moderation) private var moderation

    var body: some View {
        if let moderation, createdBy != moderation.readerId {
            Button("Report this boulder", systemImage: "flag") { moderation.report(target) }
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, BWSpace.m)
        }
    }
}
