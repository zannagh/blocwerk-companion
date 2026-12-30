import SwiftUI

/// "Gym settings", for the people who run the gym.
struct GymSettingsPage: View {
    let gymId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            GymSettingsContent(gymId: gymId, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this gym.") }
        }
    }
}
