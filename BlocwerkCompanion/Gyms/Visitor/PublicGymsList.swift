import SwiftUI

/// The rows of the gyms. Nothing at all while the first page is read, and for an instance with none to show.
struct PublicGymsList: View {
    let open: (PublicGymVisit) -> Void
    @State private var model: PublicGymsModel

    init(api: VisitorGymAPI, open: @escaping (PublicGymVisit) -> Void) {
        self.open = open
        _model = State(initialValue: PublicGymsModel(api: api))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if !model.gyms.isEmpty {
                heading
                rows
            } else if model.failed {
                heading
                BWEmptyState(message: VisitorGymModel.unavailable) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await model.load() }
    }

    private var heading: some View {
        Text("Gyms")
            .bwFont(.sectionTitle)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var rows: some View {
        ForEach(model.gyms) { gym in
            Button { open(PublicGymVisit(gymId: gym.id)) } label: {
                PlaceRow(symbol: "building.2", name: gym.name, detail: gym.address)
            }
            .buttonStyle(.plain)
        }
        if model.failed {
            Text(VisitorGymModel.unavailable).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        if model.nextPage != nil {
            Button("More gyms") { Task { await model.more() } }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(model.isReading)
        }
    }
}
