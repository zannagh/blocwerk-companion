import Foundation

/// When the app may offer to turn notifications on: never at first launch, only after something worth hearing back
/// about (a comment, a logged send, a boulder set), only while iOS has not been asked yet, and not again within 14
/// days of a "Not now".
struct PushPromptPolicy {
    static let waitAfterNotNow: TimeInterval = 14 * 24 * 60 * 60
    private static let notNowKey = "pushPromptNotNowAt"

    var defaults: UserDefaults = .standard

    func shouldOffer(systemNotAskedYet: Bool, now: Date = .now) -> Bool {
        guard systemNotAskedYet else {
            return false
        }
        guard let declined = defaults.object(forKey: Self.notNowKey) as? Date else {
            return true
        }
        return now.timeIntervalSince(declined) >= Self.waitAfterNotNow
    }

    func notNow(at now: Date = .now) {
        defaults.set(now, forKey: Self.notNowKey)
    }
}
