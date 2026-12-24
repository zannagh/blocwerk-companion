import SwiftUI

/// "Add boulders" to a gym's section.
struct SectionBoulderAddPage: View {
    let gymId: UUID
    let sectionId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        if let service = GymServices.service(for: instances) {
            SectionBoulderAddContent(gymId: gymId, sectionId: sectionId, usesFont: prefersFont, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to add boulders.") }
        }
    }
}
