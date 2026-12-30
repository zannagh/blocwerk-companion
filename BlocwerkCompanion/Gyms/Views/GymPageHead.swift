import SwiftUI

/// Above all pages of a gym: the way back to all gyms during a session here, its name with its star and menu, and what
/// there is to say about it.
struct GymPageHead: View {
    let gym: Gym
    /// Nil where the instance has no stars.
    var star: (() -> Void)?
    var isOpenHere = false
    var notices: [GymMapNotice] = []

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented

    var body: some View {
        SessionBackLink(place: .gym(gym.id))
        HStack(spacing: BWSpace.xs) {
            // During a session here the page may be the first of its tab: then there is nothing to go back to.
            if isPresented {
                Button("Back", systemImage: "chevron.left") { dismiss() }
                    .buttonStyle(.bwIcon)
            }
            BWPageTitle(title: gym.name) {
                if let star {
                    GymStarButton(gym: gym, action: star)
                }
                if gym.offersReport {
                    ModerationMenu(target: ReportTarget(kind: .gym, targetId: gym.id, wallId: nil))
                }
            }
        }
        if isOpenHere, !gym.isHidden {
            GymSessionHere()
        }
        ForEach(notices, id: \.text) { BWNotice(text: $0.text, kind: $0.isError ? .danger : .info) }
    }
}
