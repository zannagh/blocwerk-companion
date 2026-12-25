import SwiftUI

/// Who the gym is: the way back to all gyms during a session here, its name with its menu, and its address.
struct GymPageHead: View {
    let gym: Gym

    var body: some View {
        SessionBackLink(place: .gym(gym.id))
        BWPageTitle(title: gym.name) {
            if gym.offersReport {
                ModerationMenu(target: ReportTarget(kind: .gym, targetId: gym.id, wallId: nil))
            }
        }
        Text(gym.address).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }
}
