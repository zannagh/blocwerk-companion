import Foundation

/// The body weight behind the energy estimate: the newest in Health, else the one entered in the app (kept on this
/// device only), else 70 kg.
enum HealthBodyWeight {
    static let fallback = 70.0
    /// What may be entered, in kg.
    static let range = 20.0...300.0

    private static let enteredKey = "healthBodyWeightKg"
    private static let askedKey = "healthBodyWeightAsked"

    static func resolve(health: Double?, entered: Double?) -> Double {
        health ?? entered ?? fallback
    }

    /// The weight entered in the app, if any.
    static func entered(_ defaults: UserDefaults = .standard) -> Double? {
        let kg = defaults.double(forKey: enteredKey)
        return range.contains(kg) ? kg : nil
    }

    /// nil, or a weight out of range, forgets it.
    static func enter(_ kg: Double?, _ defaults: UserDefaults = .standard) {
        if let kg, range.contains(kg) {
            defaults.set(kg, forKey: enteredKey)
        } else {
            defaults.removeObject(forKey: enteredKey)
        }
        defaults.set(true, forKey: askedKey)
    }

    /// Asked once only, after a session, while Health has no weight.
    static func wasAsked(_ defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: askedKey)
    }

    static func declined(_ defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: askedKey)
    }

    /// Pounds where the locale measures in US units, else kilograms. Kept in kg whatever is shown.
    static func unit(_ locale: Locale = .current) -> UnitMass {
        locale.measurementSystem == .us ? .pounds : .kilograms
    }

    /// A weight typed in `unit`, with a comma or a point, in kg.
    static func parse(_ text: String, unit: UnitMass = HealthBodyWeight.unit()) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
            .map { Measurement(value: $0, unit: unit).converted(to: .kilograms).value }
            .flatMap { range.contains($0) ? $0 : nil }
    }

    /// The number to show in a field, in `unit`.
    static func number(_ kg: Double, unit: UnitMass = HealthBodyWeight.unit()) -> String {
        Measurement(value: kg, unit: UnitMass.kilograms).converted(to: unit).value
            .formatted(.number.precision(.fractionLength(0...1)))
    }

    /// The weight with its unit, as in "70 kg" or "154.3 lb".
    static func label(_ kg: Double, unit: UnitMass = HealthBodyWeight.unit()) -> String {
        "\(number(kg, unit: unit)) \(unit.symbol)"
    }
}
