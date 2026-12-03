import Foundation

/// What to say when the instance refused a workout picked by hand.
enum HealthMessage {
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
