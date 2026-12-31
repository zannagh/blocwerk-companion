import SwiftUI

/// "Add a gym".
struct GymAddPage: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    var body: some View {
        if auth.state.isSignedIn, let service = GymServices.service(for: instances) {
            GymAddContent(service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to add a gym.") }
                .bwTopBar()
        }
    }
}
