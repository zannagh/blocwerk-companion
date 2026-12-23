import SwiftUI

/// A gym's page, read from the active instance.
struct GymPage: View {
    let gymId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let gyms = GymServices.service(for: instances), let log = SessionServices.service(for: instances) {
            GymContent(gymId: gymId, gyms: gyms, log: log)
                .moderationPresenter()
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this gym.") }
        }
    }
}
