import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if settings.instanceURL == nil {
            OnboardingView()
        } else {
            MainTabView()
        }
    }
}
