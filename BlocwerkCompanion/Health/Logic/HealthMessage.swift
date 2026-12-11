import Foundation

/// What Health says to the climber.
enum HealthMessage {
    /// Why the switch is off although something is still going on.
    static func note(_ status: HealthStatus) -> String? {
        switch status {
        case .offHere:
            "Your account uses Apple Health, but this device does not yet, for example after reinstalling. Switch it on to continue; activities older than two days are then only offered on their page. Or delete what your instance stores without switching on."
        case .offPending:
            "Switched off on this device. Your instance could not be reached; it deletes the Health times and ratings the next time the app reaches it."
        case .unavailable, .off, .on:
            nil
        }
    }

    /// "Save to Health" adds nothing while Health shows no workout of another source: it could not rule out a duplicate.
    static let cantSeeOthers = "Blocwerk can't see your other workouts, so it can't avoid duplicates. Allow reading workouts: open the Health app, tap Sharing, then Apps > Blocwerk, and turn on Workouts under reading. Then open Blocwerk again."

    /// Before a sign-out while the instance has not heard of a switch-off.
    static let leftOnInstance = "Your instance could not be reached and still holds the Health times you switched off. They are deleted if you sign in to this account on this device again."

    static func timed(_ count: Int, since: Date) -> String {
        let day = since.formatted(.dateTime.day().month(.abbreviated))
        return switch count {
        case 0: "No activity since \(day) takes its length from Health yet."
        case 1: "1 activity since \(day) takes its length from Health."
        default: "\(count) activities since \(day) take their length from Health."
        }
    }

    /// When the instance refused a workout picked by hand.
    static func refusal(_ reason: String) -> String {
        switch reason {
        case "typed": "You typed this activity's length, so it stays."
        case "stale": "The activity has just changed. Try again."
        case "overlap": "Another activity already uses this workout's time."
        case "notEnabled": "Apple Health is switched off for your account."
        default: "The instance did not accept this workout."
        }
    }
}
