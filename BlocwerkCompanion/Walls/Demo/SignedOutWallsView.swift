import SwiftUI

/// The Walls tab signed out while the demo wall is not there to read: "Loading" while it is asked, a Retry and the
/// sign-in when it could not be (offline on the first start, the instance down; it is also asked again by itself,
/// `DemoAutoRetry`), the sign-in card on an instance with no demo.
struct SignedOutWallsView: View {
    static let failedTitle = "The demo wall could not be loaded"

    @Environment(DemoWallReader.self) private var demoWall
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openSignIn) private var openSignIn

    var body: some View {
        BWPage {
            switch WallsTabRules.signedOutScreen(demoWall.state) {
            case .loading:
                BWPageTitle("Walls")
                BWLoadingText()
            case .failed(let message):
                BWPageTitle("Walls")
                BWEmptyState(title: Self.failedTitle, message: "\(message) Check the connection, or try again.") {
                    Button("Retry", action: retry)
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    if let openSignIn {
                        Button("Sign in") { openSignIn() }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
            case .signIn:
                BWPageTitle("Home walls")
                SignInCard()
            }
            PublicWallsSection()
            PublicGymsSection()
        }
        .bwTopBar()
        .modifier(DemoAutoRetry())
    }

    private func retry() {
        if let active = instances.active {
            Task { await demoWall.load(instance: active) }
        }
    }
}
