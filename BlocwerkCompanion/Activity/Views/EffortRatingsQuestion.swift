import SwiftUI

/// Ratings from Apple Health count in the effort statistics only after a yes to exactly that. The app has no switch to
/// take it back, so the row below leads to the website's account settings.
struct EffortRatingsQuestion: View {
    let model: EffortStatisticsModel
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(Self.question(count))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            Button("Yes, count them") { Task { await model.countHealthRatings() } }
                .buttonStyle(.bwSecondary)
                .disabled(model.isSaving)
            if model.saveFailed {
                Text("That was not saved. Please try again.")
                    .bwFont(.small)
                    .foregroundStyle(.bwDangerText)
            }
            WebLinkRow(title: "Profile > Account", hint: "Opens in the browser", path: "/profile?tab=account")
        }
        .bwCard(padding: BWSpace.xl)
    }

    static func question(_ count: Int) -> String {
        let waiting = count == 1 ? "1 rating is" : "\(count) ratings are"
        return "\(waiting) from Apple Health and not counted. Count ratings from Apple Health here, future ones too? "
            + "You can take that back under Profile > Account. Lengths from workouts count in the load already."
    }
}
