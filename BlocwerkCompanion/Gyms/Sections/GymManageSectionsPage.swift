import SwiftUI

/// All sections of a gym, read from the active instance.
struct GymManageSectionsPage: View {
    let gymId: UUID

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let gyms = GymServices.service(for: instances) {
            GymManageSectionsContent(gymId: gymId, service: gyms)
        } else {
            BWPage { BWEmptyState(message: "Sign in to see this gym.") }
        }
    }
}
