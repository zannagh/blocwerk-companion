import SwiftUI

/// The wall's switch for grades between two neighbours, as on the web. Moderators may change it too.
struct WallGradesCard: View {
    /// Nil from a server without the switch.
    let isAllowed: Bool?
    let allow: (Bool) -> Void

    var body: some View {
        BWCard(title: "Grades") {
            if let isAllowed {
                WallToggleRow(
                    title: "Allow grades in between",
                    hint: "A boulder between 6B+ and 6C can then be graded 6B+/6C (V4+/5). It counts with the points in the "
                        + "middle, and a filter for either grade finds it. Boulders keep the grades they have until somebody "
                        + "changes them. Switched off again, they keep them too, but nobody can pick a new one.",
                    isOn: isAllowed, set: allow)
            } else {
                Text("This server is too old to change the wall's grades from the app. Its website may be able to.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
