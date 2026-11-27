import SwiftUI

/// Switches between light and dark on this iPhone, like the web app's top bar.
struct AppearanceToggleButton: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        Button(isDark ? "Use light theme" : "Use dark theme", systemImage: isDark ? "sun.max" : "moon") {
            settings.setAppearance(isDark ? .light : .dark)
        }
        .buttonStyle(BWIconButtonStyle(color: .white.opacity(0.8)))
    }
}
