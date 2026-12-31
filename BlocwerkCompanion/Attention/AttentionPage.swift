import SwiftUI

/// "Needs your attention": everything that waits for the person, grouped by kind.
struct AttentionPage: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(AttentionBadge.self) private var badge
    @Environment(\.scenePhase) private var scenePhase
    /// Whom the list is read for.
    @State private var owner: String?
    @State private var model: AttentionModel?

    var body: some View {
        BWPage {
            BWPageTitle("Needs your attention")
            if let message = model?.message {
                BWNotice(text: message)
            }
            content
        }
        .refreshable { await reload() }
        .task {
            if model == nil, let service = AttentionServices.current(instances: instances) {
                (model, owner) = (AttentionModel(service: service), AttentionServices.owner(instances: instances, auth: auth))
            }
            await reload()
        }
        // Back from the website, where an entry may just have been answered.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await reload() }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model?.state ?? .loading {
        case .loading:
            BWLoadingText()
        case .unavailable:
            BWEmptyState(message: "This Blocwerk site is not up to date yet.")
        case .failed:
            BWEmptyState(title: "Could not load", message: "Check the connection and try again.") {
                Button("Try again") { Task { await reload() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let list) where list.count == 0:
            BWEmptyState(
                title: "Nothing waits for you",
                message: "Requests, reports and updates that need your answer show up here.")
        case .loaded(let list):
            entries(list)
        }
    }

    @ViewBuilder
    private func entries(_ list: AttentionList) -> some View {
        let many = list.count == 1 ? "1 entry" : "\(list.count) entries"
        note("\(many). Each one goes away once somebody has dealt with it.")
        if list.moreReports > 0 {
            let more = list.moreReports == 1 ? "1 more report waits" : "\(list.moreReports) more reports wait"
            note("The oldest reports are listed. \(more) after them.")
        }
        ForEach(list.groups) { group in
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("\(group.title) (\(group.entries.count))")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if group.entries.first?.known == .newGym {
                    note("Already open. Nobody waits for an answer.")
                }
                ForEach(group.entries) { entry in
                    AttentionEntryCard(
                        entry: entry, isBusy: model?.isBusy ?? false,
                        failure: model?.failedEntry == entry.id ? model?.message : nil
                    ) { answer in
                        Task { await give(entry, answer) }
                    }
                }
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }

    private func give(_ entry: AttentionEntry, _ answer: AttentionAnswer) async {
        await model?.answer(entry, answer)
        handToBadge()
    }

    private func reload() async {
        await model?.load()
        handToBadge()
    }

    private func handToBadge() {
        switch model?.state {
        case .loaded(let list): badge.take(list.count, owner: owner)
        case .unavailable: badge.take(nil, owner: owner)
        default: break
        }
    }
}
