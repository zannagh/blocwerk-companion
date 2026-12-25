import SwiftUI

/// One boulder of a gym's section: what it is, the reader's logs and stars, comments and beta videos.
struct SectionBoulderPage: View {
    let gymId: UUID
    /// Nil from a link: read from the boulder first.
    let sectionId: UUID?
    let boulderId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            Group {
                if let sectionId {
                    SectionBoulderContent(gymId: gymId, sectionId: sectionId, boulderId: boulderId, service: service)
                } else {
                    LinkedSectionBoulder(gymId: gymId, boulderId: boulderId, service: service)
                }
            }
            .moderationPresenter()
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this boulder.") }
        }
    }
}
