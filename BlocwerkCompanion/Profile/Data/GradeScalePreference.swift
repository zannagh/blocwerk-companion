import Foundation

/// The grading system the account prefers (`font` or `v`), remembered per instance when the profile loads or saves,
/// so the setter's grade picker can open on it as the web's does.
enum GradeScalePreference {
    private static func key(_ instance: String) -> String {
        "gradeScale.\(instance)"
    }

    static func remember(_ scale: String, instance: String, defaults: UserDefaults = .standard) {
        defaults.set(scale, forKey: key(instance))
    }

    /// True for Fontainebleau (also when nothing is remembered, as the account default is).
    static func prefersFont(instance: String, defaults: UserDefaults = .standard) -> Bool {
        defaults.string(forKey: key(instance)) != "v"
    }
}
