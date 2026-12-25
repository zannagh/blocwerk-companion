import SwiftUI

/// The wall's current update as a page of its own, where a notification leads: its review, or how it ended. Says so when
/// none waits (another admin was first).
struct WallUpdatePage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(WallNavigator.self) private var navigator
    @Environment(\.openURL) private var openURL
    @State private var model = WallUpdateModel()

    var body: some View {
        Group {
            if let run = model.shown {
                UpdateReviewContent(wallId: wallId, runId: run.id, isPushed: true, openings: navigator.openings)
                    .id(run.id)
            } else {
                BWPage {
                    BWBackTitle(title: "Review the update")
                    if let failure = model.failure {
                        BWEmptyState(title: "The update could not be read", message: failure) {
                            Button("Try again") { Task { await model.load(wallId, from: client) } }
                                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                        }
                    } else if model.isRead {
                        none
                    } else {
                        BWLoadingText()
                    }
                }
                .refreshable { await model.load(wallId, from: client) }
                .task { await model.load(wallId, from: client) }
            }
        }
        .bwTopBar()
        // Another notification while the page is open: a new run, or news of this one.
        .onChange(of: navigator.openings) { Task { await model.load(wallId, from: client) } }
    }

    /// The steps before the review are on the web only.
    private var none: some View {
        BWEmptyState(message: "No update of this wall is waiting for its review.") {
            if model.isBeforeReview, let url = instances.pageURL(WallRoute.wallUpdate(wallId).webPath) {
                Button("Open on the web") { openURL(url) }
                    .buttonStyle(BWSecondaryButtonStyle())
                    .accessibilityHint("Opens the browser")
            }
        }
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
