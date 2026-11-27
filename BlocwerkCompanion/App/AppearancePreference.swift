import UIKit

/// Follows the system unless the user picked a theme.
enum AppearancePreference: String, CaseIterable {
    case system
    case light
    case dark

    var title: String {
        rawValue.capitalized
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Set on the windows: `preferredColorScheme(nil)` does not reliably return to the system theme.
    @MainActor
    func apply() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.overrideUserInterfaceStyle = interfaceStyle
            }
        }
    }
}
