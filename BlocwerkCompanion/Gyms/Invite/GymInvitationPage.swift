import SwiftUI

/// Where an invitation to help run a gym is answered.
struct GymInvitationPage: View {
    let token: String

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = GymServices.service(for: instances) {
            GymInvitationContent(token: token, service: service)
        } else {
            BWPage { BWEmptyState(message: "Sign in to open this invitation.") }
        }
    }
}
