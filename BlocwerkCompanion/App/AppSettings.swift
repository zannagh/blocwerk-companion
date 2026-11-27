import Foundation
import Observation

/// User settings kept in the app's defaults. No secrets belong here.
@MainActor
@Observable
final class AppSettings {
    private static let instanceKey = "instanceURL"

    private static let appearanceKey = "appearance"

    private let defaults: UserDefaults

    private(set) var instanceURL: URL?
    private(set) var appearance: AppearancePreference

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        instanceURL = defaults.string(forKey: Self.instanceKey).flatMap(InstanceURL.parse)
        appearance = defaults.string(forKey: Self.appearanceKey)
            .flatMap(AppearancePreference.init) ?? .system
    }

    /// Stores the instance address. Returns false and changes nothing when the text is not usable.
    @discardableResult
    func setInstance(_ text: String) -> Bool {
        guard let url = InstanceURL.parse(text) else {
            return false
        }
        instanceURL = url
        defaults.set(url.absoluteString, forKey: Self.instanceKey)
        return true
    }

    func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
    }
}
