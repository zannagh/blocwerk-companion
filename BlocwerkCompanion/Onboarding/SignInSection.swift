import SwiftUI

struct SignInSection: View {
    var body: some View {
        Section {
            Button("Sign in") {}
                .disabled(true)
        } footer: {
            Text("Sign-in is coming soon. Captures stay on this iPhone until you share them.")
        }
    }
}
