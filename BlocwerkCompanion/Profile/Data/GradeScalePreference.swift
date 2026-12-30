import Foundation

/// The grading system the account prefers (`font` or `v`), remembered per instance when the profile loads or saves,
/// so the setter's grade picker can open on it as the web's does, and climbs logged by grade show in it.
enum GradeScalePreference {
    private static func key(_ instance: String) -> String {
        "gradeScale.\(instance)"
    }

    /// The scale as the profile names it.
    static func name(usesFont: Bool) -> String {
        usesFont ? "font" : "v"
    }

    static func remember(_ scale: String, instance: String, defaults: UserDefaults = .standard) {
        guard defaults.string(forKey: key(instance)) != scale else {
            return
        }
        defaults.set(scale, forKey: key(instance))
        NotificationCenter.default.post(name: .gradeScaleChanged, object: nil)
    }

    /// True for Fontainebleau (also when nothing is remembered, as the account default is).
    static func prefersFont(instance: String, defaults: UserDefaults = .standard) -> Bool {
        defaults.string(forKey: key(instance)) != "v"
    }
}

extension GradeScalePreference {
    private static func gymKey(_ instance: String) -> String {
        "gymGrades.\(instance)"
    }

    /// All the profile says about grades: the scale, and whether gyms with their own grades are read in it too.
    static func remember(_ profile: MeProfile, instance: String, defaults: UserDefaults = .standard) {
        let usual = profile.gymGrades == "usual"
        guard defaults.bool(forKey: gymKey(instance)) != usual else {
            return remember(profile.gradeScale, instance: instance, defaults: defaults)
        }
        defaults.set(usual, forKey: gymKey(instance))
        // Told once for both, after both are written.
        defaults.set(profile.gradeScale, forKey: key(instance))
        NotificationCenter.default.post(name: .gradeScaleChanged, object: nil)
    }

    /// False only once the account chose its usual scale in gyms.
    static func seesLevels(instance: String, defaults: UserDefaults = .standard) -> Bool {
        !defaults.bool(forKey: gymKey(instance))
    }

    /// The same for the screens: the choice is the signed-in account's, and a visitor sees the gym's levels.
    static func seesLevels(instance: String?, isSignedIn: Bool, defaults: UserDefaults = .standard) -> Bool {
        guard isSignedIn, let instance else {
            return true
        }
        return seesLevels(instance: instance, defaults: defaults)
    }
}

extension Notification.Name {
    /// Posted when the scale remembered for an instance is another one.
    static let gradeScaleChanged = Notification.Name("gradeScaleChanged")
}
