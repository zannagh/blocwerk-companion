import SwiftUI

/// "Report this boulder" at the foot of the boulder page, for a name, rule or photo that breaks the community rules.
/// Only for a reader with an account, once the boulder's `boulder-meta` says who made it, and never on the reader's own
/// boulder; the boulder stays on the wall. Signed out (the demo) it is "Report a problem", a mail to the operator with
/// the boulder's link.
struct BoulderReportRow: View {
    let target: ReportTarget
    /// Who made the boulder; nil until its `boulder-meta` is read.
    var creator: BoulderCreator?

    @Environment(\.moderation) private var moderation
    @Environment(\.wallGates) private var gates
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let moderation {
            if let creator, creator.id != moderation.readerId {
                Button("Report this boulder", systemImage: "flag") { moderation.report(target) }
                    .modifier(BoulderReportRowStyle())
            }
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
