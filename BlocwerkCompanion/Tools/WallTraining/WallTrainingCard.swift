import SwiftUI

/// The Guides page's "Wall Training" card, as on the web: only for an account that sees Wall Training (switched on, or
/// still holding projects), and never against an instance without the app's routes.
struct WallTrainingCard: View {
    var body: some View {
        BWCard(title: TrainingText.title) {
            NavigationLink(value: AppTool.wallTraining) {
                HStack {
                    Label("Label photos to train the hold detector", systemImage: AppTool.wallTraining.symbol)
                        .bwFont(.button)
                        .foregroundStyle(.bwTextHeading)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    /// The last visibility answer per instance, for this run of the app.
    @MainActor private static var known: [URL: Bool] = [:]

    /// Whether the account sees the card, into `visible`. The page asks, not the card: a card that is not there runs no task.
    @MainActor
    static func read(_ client: APIClient?, into visible: Binding<Bool>) async {
        guard let client else {
            visible.wrappedValue = false
            return
        }
        // The last answer for this instance shows at once; the read then confirms or hides it.
        visible.wrappedValue = known[client.baseURL] ?? false
        if let overview = try? await HTTPWallTrainingService(client: client).overview() {
            visible.wrappedValue = overview.visible
            known[client.baseURL] = overview.visible
        }
    }
}
