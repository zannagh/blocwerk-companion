import SwiftUI

/// "Reports", for the people who run the gym.
struct GymReportsPage: View {
    let gymId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            GymReportsContent(gymId: gymId, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this gym.") }
        }
    }
}
