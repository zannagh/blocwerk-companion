import SwiftUI

/// "You're in a session here", above all pages of the gym.
struct GymSessionHere: View {
    @Environment(\.openSession) private var openSession

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Circle().fill(Color.green).frame(width: 9, height: 9).accessibilityHidden(true)
            Text("You're in a session here").bwFont(.secondary).foregroundStyle(.bwText)
            Spacer(minLength: 0)
            if let openSession {
                Button(action: openSession) {
                    Text("Go to session").bwFont(.compactButton).foregroundStyle(.bwAccent).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
