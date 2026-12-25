import SwiftUI

/// For the wall's admins: a panel update waiting for its review and Apply, with the way in, and for a day after Apply the
/// boulders it put in the archive. Nothing for anyone else, or while nothing waits.
struct WallUpdateBanner: View {
    let wallId: UUID
    let isAdmin: Bool
    let boulders: [BouldersDocumentBoulder]

    @Environment(InstanceStore.self) private var instances
    @State private var run: UpdateRunState?
    @State private var reviews: UpdateRunState?

    var body: some View {
        Group {
            if let run, run.waitsForReview || run.isWorking {
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    Text(UpdateRunCopy.bannerTitle(run)).bwFont(.button).foregroundStyle(.bwTextHeading)
                    Text(UpdateRunCopy.bannerHint(run)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    if run.waitsForReview {
                        Button("Review the update") { reviews = run }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(BWSpace.l)
                .background(.bwInfoBg, in: .rect(cornerRadius: BWRadius.card))
            } else if let run, !archived(by: run).isEmpty {
                ArchivedByUpdateCard(wallId: wallId, boulders: archived(by: run))
            } else {
                Color.clear.frame(height: 0)
            }
        }
        .sheet(item: $reviews, onDismiss: { Task { await load() } }, content: { run in
            UpdateReviewPage(wallId: wallId, runId: run.id)
        })
        .task(id: isAdmin) { await load() }
    }

    private func archived(by run: UpdateRunState) -> [UpdateArchivedBoulder] {
        // No sample wall has a boulder an update archived.
        DebugLaunch.updateIsDone ? run.bouldersToArchive : run.waitingInArchive(of: boulders)
    }

    private func load() async {
        guard isAdmin, let client else {
            // No longer an admin (or signed out): the old run's banner and its way in go too.
            run = nil
            return
        }
        // Another admin's discard, or a role taken away: no banner rather than an error.
        run = try? await client.currentUpdateRun(wallId)
    }

    private var client: APIClient? {
        #if DEBUG
        if DebugLaunch.usesWallFixtures {
            return FixtureUpdateReviewProtocol.client()
        }
        #endif
        return instances.client
    }
}
