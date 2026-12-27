import SwiftUI

/// A gym's star: filled when the reader keeps it among their favourites.
struct GymStarButton: View {
    let gym: Gym
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: gym.isStarred ? "star.fill" : "star")
                .font(.title3)
                .foregroundStyle(gym.isStarred ? Color.bwAccent : .bwTextSecondary)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Favourite: \(gym.name)")
        .accessibilityAddTraits(gym.isStarred ? .isSelected : [])
        .accessibilityIdentifier("gym-star")
    }
}
