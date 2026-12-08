import SwiftUI

/// The wall settings' "3D runners (photo-real view)", as on the web, folded until opened: the work waiting for a runner,
/// the runners that can serve the wall with their own controls, and approving another admin's shared runner. Runners
/// are created on the web only: the runner key it shows once would outlive this device's key.
struct WallRunnersCard: View {
    let wallId: UUID

    @Environment(\.wallAdmin) private var service
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances
    @State private var model: WallRunnersModel
    @State private var isOpen = DebugLaunch.opensRunners

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: WallRunnersModel(wallId: wallId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            DisclosureGroup(isExpanded: $isOpen) {
                content.padding(.top, BWSpace.l)
            } label: {
                Text("3D runners (photo-real view)")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
            }
            .tint(.bwTextSecondary)
        }
        .bwCard()
        .task(id: isOpen) {
            if isOpen, model.card == nil {
                await model.load(service)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(Self.blurb).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let card = model.card {
                RunnerJobsList(jobs: card.jobs)
                runners(card)
                Text(Self.sharedHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
                footer(card)
            } else if model.failure == nil {
                BWLoadingText()
            }
        }
        .disabled(model.isBusy)
    }

    @ViewBuilder
    private func runners(_ card: WallRunners) -> some View {
        Text("Runners").bwFont(.button).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
        if card.runners.isEmpty {
            Text("No 3D runner serves this wall. That is fine: create one on the web only if you have a machine with a GPU.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        ForEach(card.runners) { runner in
            RunnerRow(runner: runner, model: model, locked: !card.canChangeRunners)
        }
    }

    @ViewBuilder
    private func footer(_ card: WallRunners) -> some View {
        if !card.enabled {
            Text("3D runners are turned off on this server (RUNNERS__MODE=off), so no new runner can be created.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        } else if !card.canChangeRunners {
            Text("Not available in a session signed in with an API key. Sign in normally to create, revoke, share or approve a 3D runner.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        } else {
            Text("New runners are created on the web, where their key is shown once.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let url = instances.pageURL("/walls/\(WallPaths.id(wallId))") {
                Button("Create a runner on the web") { openURL(url) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    static let blurb = "Optional. The photo-real view needs a GPU. A 3D runner is a machine with one (a gaming PC, a rented "
        + "GPU box, a Mac) that connects out to Blocwerk with a runner key, takes the training and sends back only the "
        + "result; no open ports needed. Everything else (photos, camera positions, alignment, export) stays on this "
        + "server. Without a runner nothing changes: captures finish as before, and a photo-real view that waits for a "
        + "runner is added whenever one picks it up."

    static let sharedHint = "Shared runners (offered by a site admin) are listed above too. One trains this wall's "
        + "photo-real view only once you tick Let this runner train this wall on it, and only while none of this wall's "
        + "own runners is online. This wall's capture photos (metadata removed) then go to that machine, which someone "
        + "else owns."
}
