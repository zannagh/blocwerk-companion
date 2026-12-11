import SwiftUI

/// A wall carousel page that only a wall's climbers see (members, activity), as a read-only reader gets it: what it
/// would show, and the way to sign in.
struct ReadOnlyWallPage: View {
    let page: WallPage
    let message: String
    let action: String

    var body: some View {
        BWPage {
            BWPageTitle(page.title)
            BWEmptyState(message: message) {
                SignInPrompt(action: action, compact: true)
            }
        }
    }
}
