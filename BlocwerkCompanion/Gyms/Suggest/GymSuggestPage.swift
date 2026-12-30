import SwiftUI

/// "Suggest a gym". The words are the website's.
struct GymSuggestPage: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    var body: some View {
        if auth.state.isSignedIn, let service = GymServices.service(for: instances) {
            GymSuggestContent(service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to suggest a gym.") }
                .bwTopBar()
        }
    }
}
