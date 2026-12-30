import SwiftUI

/// What `GymInvitationPage` shows once it knows where to ask, in the website's words. It names the gym and the role,
/// never who sent it.
struct GymInvitationContent: View {
    private let token: String
    @State private var model: GymJoinModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(AuthStore.self) private var auth
    @Environment(InstanceStore.self) private var instances
    @Environment(WallNavigator.self) private var navigator

    init(token: String, service: any GymService) {
        self.token = token
        _model = State(initialValue: GymJoinModel(token: token, service: service))
    }

    var body: some View {
        BWPage { page }
            .bwTopBar()
            .task { await model.load() }
            .onChange(of: model.joined) {
                if let gymId = model.joined {
                    open(gymId)
                }
            }
            .onChange(of: model.error) {
                if let error = model.error {
                    AccessibilityNotification.Announcement(error).post()
                }
            }
    }

    @ViewBuilder
    private var page: some View {
        switch model.step {
        case .loading:
            BWLoadingText()
        case .offered(let offer):
            offered(offer)
        case .held(let gymId, let gymName):
            BWPageTitle(gymName)
            Text(GymJoinModel.alreadyHeld).bwFont(.body).foregroundStyle(.bwText)
            Button("Open the gym") { open(gymId) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        case .refused(let message):
            BWEmptyState(title: "This invitation doesn't work", message: message)
        case .unsupported:
            unsupported
        case .failed(let message):
            BWEmptyState(title: "The invitation is not available", message: message) {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        }
    }

    @ViewBuilder
    private func offered(_ offer: GymInvitationOffer) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            BWPageTitle("Help run \(offer.gymName)?")
            Text(offer.gymAddress).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("You are invited as \(offer.isAdmin ? "an admin" : "a moderator").")
            Text(offer.isAdmin
                ? "You can change the gym, invite others, and manage every wall in it."
                : "You can help look after every wall in the gym.")
            Text("The others who run the gym see your name.")
            Text("You can stop at any time. A wall you added stays yours then.")
        }
        .bwFont(.body)
        .foregroundStyle(.bwText)
        .bwCard()
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if auth.mustAgreeToTerms {
            TermsRequiredButton(action: "help run it")
        } else {
            Button("Accept") { Task { await model.accept() } }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.isBusy)
        }
        Button("Not now") { dismiss() }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
    }

    /// An older instance: the website may still take it.
    @ViewBuilder
    private var unsupported: some View {
        BWPageTitle("Invitation")
        BWEmptyState(message: "This instance takes no answers to invitations from the app.")
        if let url = webURL {
            Button("Open on the web") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Opens the browser")
        }
    }

    /// The link as it was sent: the token stands behind the #, which no browser sends on.
    private var webURL: URL? {
        guard let page = instances.pageURL(WallRoute.gymInvitation(token: token).webPath),
              var parts = URLComponents(url: page, resolvingAgainstBaseURL: false)
        else {
            return nil
        }
        parts.fragment = token
        return parts.url
    }

    private func open(_ gymId: UUID) {
        navigator.pages = [.gym(gymId)]
    }
}
