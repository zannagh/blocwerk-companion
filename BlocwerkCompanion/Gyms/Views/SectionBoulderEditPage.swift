import SwiftUI

/// "Edit" for a boulder of a gym's section.
struct SectionBoulderEditPage: View {
    let gymId: UUID
    let sectionId: UUID
    let boulderId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        if let service = GymServices.service(for: instances) {
            SectionBoulderEditContent(
                sectionId: sectionId,
                model: SectionBoulderEditModel(gymId: gymId, boulderId: boulderId, usesFont: prefersFont, service: service),
                spot: SectionSpotModel(gymId: gymId, sectionId: sectionId, boulderId: boulderId, service: service))
        } else {
            BWPage { BWEmptyState(message: "Sign in to change this boulder.") }
        }
    }
}
