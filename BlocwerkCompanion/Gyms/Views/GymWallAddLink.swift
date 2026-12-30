import SwiftUI

/// "Add a wall" under a gym's walls, for the people who run it, on an instance that takes one from the app.
struct GymWallAddLink: View {
    let gym: Gym

    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?

    var body: some View {
        if gym.myRole != nil, !gym.isHidden, isOffered {
            NavigationLink("Add a wall", value: WallRoute.createGymWall(gymId: gym.id, gymName: gym.name))
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    /// Not until the instance has said so.
    private var isOffered: Bool {
        contract?.served?.takesWallsInGyms == true || DebugLaunch.tabSamples?.contains("gyms") == true
    }
}
