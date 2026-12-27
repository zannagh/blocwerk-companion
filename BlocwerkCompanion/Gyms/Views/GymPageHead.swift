import SwiftUI

/// Who the gym is: the way back to all gyms during a session here, its name with its menu, and its address.
struct GymPageHead: View {
    let gym: Gym
    /// Nil where the instance has no stars.
    var star: (() -> Void)?

    var body: some View {
        SessionBackLink(place: .gym(gym.id))
        BWPageTitle(title: gym.name) {
            if let star {
                GymStarButton(gym: gym, action: star)
            }
            if gym.offersReport {
                ModerationMenu(target: ReportTarget(kind: .gym, targetId: gym.id, wallId: nil))
            }
        }
        Text(gym.address).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }
}
