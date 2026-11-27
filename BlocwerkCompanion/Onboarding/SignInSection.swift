import SwiftUI

struct SignInSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Button("Sign in") {}
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(true)
            Text("Sign-in is coming soon. Captures stay on this iPhone until you share them.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
