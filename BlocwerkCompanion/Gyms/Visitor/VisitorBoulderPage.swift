import SwiftUI

/// One boulder for a visitor: what its label at the wall says.
struct VisitorBoulderPage: View {
    private let gymId: UUID
    /// Opened by a link: the way to its section is not behind it.
    private let isLinked: Bool
    @State private var model: SectionBoulderModel

    init(gymId: UUID, boulderId: UUID, isLinked: Bool, service: any GymService) {
        self.gymId = gymId
        self.isLinked = isLinked
        _model = State(initialValue: SectionBoulderModel(gymId: gymId, boulderId: boulderId, service: service))
    }

    var body: some View {
        BWPage {
            if let boulder = model.detail {
                loaded(boulder)
            } else if model.isMissing {
                BWPageTitle("Boulder")
                BWEmptyState(message: "Boulder not found.") { SignInPrompt(action: "see more", compact: true) }
            } else if model.error != nil {
                BWEmptyState(message: VisitorGymModel.unavailable) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .visitorPill(onWall: false)
        .refreshable { await model.load() }
        .task { await model.load() }
    }

    @ViewBuilder
    private func loaded(_ boulder: SectionBoulderDetail) -> some View {
        SectionBoulderHead(boulder: boulder, note: nil, offersReport: false)
        if let next = boulder.nextReset {
            Text(SettingPlanWords.newOn(next)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        VisitorBoulderButtons(part: .ascent)
        VisitorBoulderButtons(part: .vote)
        if let tags = boulder.tags {
            if !tags.gym.isEmpty {
                GymSaysChips(tags: tags.gym)
            }
            VisitorBoulderButtons(part: .style)
        }
        VisitorBoulderButtons(part: .rating)
        VisitorBoulderButtons(part: .comment)
        VisitorBoulderButtons(part: .video)
        if isLinked {
            NavigationLink(value: WallRoute.gymSection(gymId: gymId, sectionId: boulder.sectionId)) {
                PlaceRow(symbol: "square.grid.2x2", name: boulder.sectionName)
            }
            .buttonStyle(.plain)
        }
    }
}
