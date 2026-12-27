import SwiftUI

/// Step 3 for a gym: the reader's own gyms first, then the list, and a search by name.
struct PastGymStep: View {
    let flow: PastFlowModel
    let gyms: (any GymService)?

    @State private var list = GymListModel()

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Which gym?")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            BWInputField(title: "Search gyms", text: $list.name)
                .autocorrectionDisabled()
            if !visibleOwn.isEmpty {
                group("Your gyms", visibleOwn)
            }
            if let error = list.error {
                BWNotice(text: error, kind: .danger)
            }
            if let listed = list.listed {
                if listed.isEmpty && visibleOwn.isEmpty {
                    BWEmptyState(message: list.isSearching ? "No gym matches." : "No gyms yet.")
                }
                group(visibleOwn.isEmpty ? "All gyms" : "Other gyms", listed.filter { !$0.isHidden })
                if list.nextPage != nil {
                    Button(list.isReadingMore ? "Loading..." : "Show more") { Task { await list.more(from: gyms) } }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                        .disabled(list.isReadingMore)
                }
            } else if list.error == nil {
                BWLoadingText()
            }
            if let error = flow.error {
                BWNotice(text: error, kind: .danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .disabled(flow.isBusy)
        .task(id: list.name) { await list.load(from: gyms) }
    }

    /// A hidden gym takes no climbs.
    private var visibleOwn: [Gym] {
        list.ownShown.filter { !$0.isHidden }
    }

    @ViewBuilder
    private func group(_ title: String, _ gyms: [Gym]) -> some View {
        if !gyms.isEmpty {
            Text(title)
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            ForEach(gyms) { gym in
                Button {
                    Task { await flow.open(.gym(gym.id)) }
                } label: {
                    PlaceRow(symbol: "building.2", name: gym.name, detail: gym.address)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
