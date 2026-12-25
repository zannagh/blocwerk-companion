import SwiftUI

/// A gym's boulder opened by a link, which does not say in which section it is: that is read first.
struct LinkedSectionBoulder: View {
    private let gymId: UUID
    private let boulderId: UUID
    private let service: any GymService
    @Environment(WallNavigator.self) private var navigator
    @State private var model: SectionBoulderModel
    /// Kept once known, so a later read that fails changes nothing here.
    @State private var sectionId: UUID?

    init(gymId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.service = service
        _model = State(initialValue: SectionBoulderModel(gymId: gymId, boulderId: boulderId, service: service))
    }

    var body: some View {
        if let sectionId {
            SectionBoulderContent(gymId: gymId, sectionId: sectionId, boulderId: boulderId, service: service)
        } else {
            BWPage {
                if model.isMissing {
                    SectionBoulderMissing(
                        webPath: WallRoute.sectionBoulder(gymId: gymId, sectionId: nil, boulderId: boulderId).webPath)
                } else if let error = model.error {
                    BWEmptyState(title: "This boulder is not available", message: error) {
                        Button("Try again") { Task { await find() } }
                            .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    }
                } else {
                    BWLoadingText()
                }
            }
            .bwTopBar()
            .refreshable { await find() }
            .task { await find() }
            .onChange(of: navigator.openings) { Task { await find() } }
        }
    }

    private func find() async {
        await model.load()
        sectionId = model.detail?.sectionId
    }
}
