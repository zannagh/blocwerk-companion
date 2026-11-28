import Foundation
import Observation

/// User settings kept in the app's defaults. No secrets belong here; the instances live in
/// `InstanceStore`.
@MainActor
@Observable
final class AppSettings {
    private static let appearanceKey = "appearance"

    private let defaults: UserDefaults

    private(set) var appearance: AppearancePreference

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = defaults.string(forKey: Self.appearanceKey)
            .flatMap(AppearancePreference.init) ?? .system
    }

    func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
    }
}
