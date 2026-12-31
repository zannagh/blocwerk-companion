import SwiftUI

/// The way to a new gym on the list's title: "Add a gym" where the instance lets every account add some, else (an older
/// instance, or one not heard from yet) "Suggest a gym" as before.
struct NewGymButton: View {
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?

    var body: some View {
        if contract?.served?.letsAccountsAddGyms == true || DebugLaunch.tabSamples?.contains("gyms") == true {
            NavigationLink("Add a gym", value: WallRoute.addGym)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else {
            SuggestGymButton()
        }
    }
}
