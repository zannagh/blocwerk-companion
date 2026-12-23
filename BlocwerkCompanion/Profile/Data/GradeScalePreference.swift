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

extension Notification.Name {
    /// Posted when the scale remembered for an instance is another one.
    static let gradeScaleChanged = Notification.Name("gradeScaleChanged")
}
