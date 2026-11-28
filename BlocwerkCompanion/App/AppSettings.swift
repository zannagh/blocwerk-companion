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

    /// The long-press magnifier's dial, as the web page offers it (1 to 16; the lens shows the photo at a quarter of
    /// the dial times its own pixels per point).
    static let lensDials = [1, 2, 4, 6, 8, 10, 12, 14, 16]
    static let defaultLensDial = 2
    private static let lensKey = "lensMagnification"

    private let defaults: UserDefaults

    private(set) var appearance: AppearancePreference
    private(set) var usesFaceID: Bool
    private(set) var lensMagnification: Int

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = defaults.string(forKey: Self.appearanceKey)
            .flatMap(AppearancePreference.init) ?? .system
        usesFaceID = defaults.bool(forKey: Self.faceIDKey)
        let stored = defaults.object(forKey: Self.lensKey) as? Int
        lensMagnification = stored.flatMap { Self.lensDials.contains($0) ? $0 : nil } ?? Self.defaultLensDial
    }

    func setUsesFaceID(_ on: Bool) {
        usesFaceID = on
        defaults.set(on, forKey: Self.faceIDKey)
    }

    func setLensMagnification(_ dial: Int) {
        let allowed = Self.lensDials.contains(dial) ? dial : Self.defaultLensDial
        lensMagnification = allowed
        defaults.set(allowed, forKey: Self.lensKey)
    }

    func setAppearance(_ appearance: AppearancePreference) {
        self.appearance = appearance
        defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
    }
}
