import SwiftUI

/// A gym's setting plan, for the people who run it.
struct SettingPlanPage: View {
    let gymId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            SettingPlanContent(gymId: gymId, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this gym.") }
        }
    }
}
