import SwiftUI

/// For the wall's admins: a panel update waiting for its review and Apply, with the way in, one that failed, and for a day
/// after Apply the boulders it put in the archive. Nothing for anyone else, or while there is none of these.
struct WallUpdateBanner: View {
    let wallId: UUID
    let isAdmin: Bool
    let boulders: [BouldersDocumentBoulder]
    /// A higher number reads the run again.
    var news = 0
    /// Told whether the failed update's card shows.
    var showsFailure: (Bool) -> Void = { _ in }

    @Environment(InstanceStore.self) private var instances
    @State private var run: UpdateRunState?
    @State private var reviews: UpdateRunState?
    @State private var isPuttingAway = false
    @State private var failure: String?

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
            } else if let run, run.hasFailed {
                UpdateFailedCard(wallId: wallId, error: run.error, isPuttingAway: isPuttingAway, failure: failure) {
                    Task { await putAway(run) }
                }
            } else if let run, !archived(by: run).isEmpty {
                ArchivedByUpdateCard(wallId: wallId, boulders: archived(by: run))
            } else {
                Color.clear.frame(height: 0)
            }
        }
        .sheet(item: $reviews, onDismiss: { Task { await load() } }, content: { run in
            UpdateReviewPage(wallId: wallId, runId: run.id)
        })
        .onChange(of: run?.hasFailed == true, initial: true) { _, failed in showsFailure(failed) }
        .task(id: [isAdmin ? 1 : 0, news]) { await follow() }
    }

    /// While the instance works on the update, asks again, so its end is shown: ready for the review, or failed.
    private func follow() async {
        await load()
        while run?.isWorking == true, (try? await Task.sleep(for: .seconds(5))) != nil {
            await load()
        }
    }

    private func putAway(_ failed: UpdateRunState) async {
        guard let client, !isPuttingAway else {
            return
        }
        isPuttingAway = true
        defer { isPuttingAway = false }
        failure = nil
        do {
            try await client.putAwayFailedUpdate(wallId, runId: failed.id)
        } catch {
            failure = "It could not be put away. Try again."
            return
        }
        await load()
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
