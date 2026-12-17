import SwiftUI

/// "Report this boulder" at the foot of the boulder page, for a name, rule or photo that breaks the community rules.
/// Only for a reader with an account, and not on a boulder the reader made; the boulder stays on the wall. Signed
/// out (the demo) it is "Report a problem", a mail to the operator with the boulder's link.
struct BoulderReportRow: View {
    let target: ReportTarget
    /// Who made the boulder, from its `boulder-meta`; nil when the instance did not say.
    var createdBy: UUID?

    @Environment(\.moderation) private var moderation
    @Environment(\.wallGates) private var gates
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let moderation, createdBy != moderation.readerId {
            Button("Report this boulder", systemImage: "flag") { moderation.report(target) }
                .modifier(BoulderReportRowStyle())
        } else if gates.isReadOnly, let mail = ProblemMail.url(about: page, what: "boulder") {
            // Signed out (the demo): no account to report with, so a mail to the operator.
            Link(destination: mail) { Label("Report a problem", systemImage: "envelope") }
                .modifier(BoulderReportRowStyle())
        }
    }

    private var page: URL? {
        guard let wallId = target.wallId else {
            return nil
        }
        return instances.pageURL(WallRoute.boulder(wallId: wallId, boulderId: target.targetId).webPath)
    }
}
