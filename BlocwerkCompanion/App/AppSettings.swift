import Foundation
import Observation

/// User settings kept in the app's defaults. No secrets belong here; the instances live in
/// `InstanceStore`.
@MainActor
@Observable
final class AppSettings {
    private static let appearanceKey = "appearance"
    /// Also read by the Keychain store when it saves a key: whether the key goes behind Face ID.
    nonisolated static let faceIDKey = "useFaceID"

    private let defaults: UserDefaults

    private(set) var appearance: AppearancePreference
    private(set) var usesFaceID: Bool

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = defaults.string(forKey: Self.appearanceKey)
            .flatMap(AppearancePreference.init) ?? .system
        usesFaceID = defaults.bool(forKey: Self.faceIDKey)
    }

    func setUsesFaceID(_ on: Bool) {
        usesFaceID = on
        defaults.set(on, forKey: Self.faceIDKey)
    }

    func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
    }
}
