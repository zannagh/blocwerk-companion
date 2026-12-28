import AuthenticationServices
import SwiftUI

/// The first screen of a fresh install: what the app is for, and the ways in. Each button ends it for good.
struct WelcomeView: View {
    /// Starts the device link with the sign-up first.
    let createAccount: () -> Void
    let signIn: () -> Void
    let signInWithApple: () -> Void
    let lookAround: () -> Void

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                content
                    .frame(minHeight: screen.size.height + screen.safeAreaInsets.top)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(.bwBg)
        .ignoresSafeArea(edges: .top)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            WelcomeHero()
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Your wall, hold by hold")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text(
                    "Set boulders on your wall from a few photos, log what you climb at home and in your gym, "
                        + "and follow your sessions and progress."
                )
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            }
            .padding(.horizontal, BWSpace.xxl)
            Spacer(minLength: BWSpace.xl)
            buttons
                .padding(.horizontal, BWSpace.xxl)
                .padding(.bottom, BWSpace.xxl)
        }
    }

    private var buttons: some View {
        VStack(spacing: BWSpace.m) {
            Button("Create an account", action: createAccount)
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            AppleSignInButton(type: .continue, action: signInWithApple)
                .frame(height: 50)
                .accessibilityLabel("Continue with Apple")
            Button("Sign in", action: signIn)
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            Button("Look around without an account", action: lookAround)
                .bwFont(.button)
                .foregroundStyle(.bwAccent)
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
            Text("Continue with Apple signs in to the account your Apple ID is linked to. If there is none, you create one next.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}
