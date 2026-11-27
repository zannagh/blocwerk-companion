import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if settings.instanceURL == nil {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .tint(.bwAccent)
        .onChange(of: settings.appearance, initial: true) { _, appearance in
            appearance.apply()
        }
    }
}
