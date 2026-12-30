import SwiftUI

/// "Suggest a gym".
struct SuggestGymButton: View {
    var body: some View {
        NavigationLink("Suggest a gym", value: WallRoute.suggestGym)
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }
}
