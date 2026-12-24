import SwiftUI

/// One boulder of a gym's section: what it is, the reader's logs and stars, comments and beta videos.
struct SectionBoulderPage: View {
    let gymId: UUID
    let sectionId: UUID
    let boulderId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            SectionBoulderContent(gymId: gymId, sectionId: sectionId, boulderId: boulderId, service: service)
                .moderationPresenter()
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this boulder.") }
        }
    }
}
