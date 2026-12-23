import SwiftUI

/// The boulders of a gym's section by the day they were set, to look at; logging one and writing about it are on the web.
struct SectionPage: View {
    let gymId: UUID
    let sectionId: UUID
    var isArchive = false

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            SectionContent(gymId: gymId, sectionId: sectionId, isArchive: isArchive, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this section.") }
        }
    }
}
