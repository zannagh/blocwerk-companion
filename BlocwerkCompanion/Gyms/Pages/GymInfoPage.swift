import SwiftUI

/// The first page of a gym: what its team needs, where it is, what is set next, the reader's climbs and the walls.
struct GymInfoPage: View {
    let gym: Gym
    let model: GymPageModel
    let service: any GymService
    let hasMap: Bool

    var body: some View {
        GymTeamBox(gym: gym, plan: model.settingPlan, loads: model.loads, hasMap: hasMap, service: service)
        GymAddressCard(name: gym.name, address: gym.address)
        if let plan = model.settingPlan {
            GymPlanCard(gymId: gym.id, plan: plan)
        }
        GymClimbsCard(model: model)
        GymWallsSection(model: model, gym: gym)
        GymWallAddLink(gym: gym)
        if gym.myRole == nil || gym.myRole?.lowercased() == "moderator", !gym.isHidden, let claiming = service as? any GymClaiming {
            GymClaimCard(gymId: gym.id, gymName: gym.name, service: claiming)
        }
    }
}
