import AuthenticationServices
import SwiftUI

/// Apple's own "Sign in with Apple" button (black on light, white on dark), full width.
struct AppleSignInButton: UIViewRepresentable {
    var type = ASAuthorizationAppleIDButton.ButtonType.signIn
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: type, style: colorScheme == .dark ? .white : .black)
        button.cornerRadius = BWRadius.md
        button.addTarget(context.coordinator, action: #selector(AppleButtonCoordinator.tapped), for: .touchUpInside)
        return button
    }

    func updateUIView(_ button: ASAuthorizationAppleIDButton, context: Context) {
        context.coordinator.action = action
    }

    func makeCoordinator() -> AppleButtonCoordinator {
        AppleButtonCoordinator(action: action)
    }
}
