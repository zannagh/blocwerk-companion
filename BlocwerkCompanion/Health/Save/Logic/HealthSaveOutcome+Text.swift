import Foundation

/// What "Save to Health" says about one activity.
extension HealthSaveOutcome {
    /// Health's own words for its errors; the instance's errors say what to check.
    static func text(for error: any Error) -> String {
        if error is APIError || error is URLError || error is DecodingError {
            return ActivityError.message(for: error, doing: "reach your instance")
        }
        return error.localizedDescription
    }

    var text: String {
        switch self {
        case .saved:
            "Saved to Apple Health as a climbing workout."
        case .waiting(let due?):
            "Saved to Apple Health from \(due.formatted(date: .omitted, time: .shortened)) while Blocwerk is open, so a Watch workout can arrive first."
        case .waiting(nil):
            "Saved to Apple Health once the session is over."
        case .notSaved(let hold):
            "Not saved to Apple Health: \(hold.text)"
        case .keptNotUpdated:
            "Saved to Apple Health earlier, but not updated: \(HealthMessage.cantSeeOthers)"
        case .failed(let error):
            "Not saved to Apple Health yet: \(error) Blocwerk tries again when it opens."
        }
    }

    /// Something the climber can act on, or should know went wrong.
    var isProblem: Bool {
        switch self {
        case .saved, .waiting, .keptNotUpdated, .notSaved(.otherWorkout), .notSaved(.deletedInHealth), .notSaved(.beforeSwitchOn),
            .notSaved(.notEndedHere): false
        case .notSaved, .failed: true
        }
    }
}

extension HealthSaveHold {
    var text: String {
        switch self {
        case .cantSeeOthers:
            HealthMessage.cantSeeOthers
        case .otherWorkout:
            "a climbing workout from your Watch or another app covers this time."
        case .deletedInHealth:
            "you deleted it in Health."
        case .notEndedHere:
            "this session was not noted as ended on this iPhone. Only the device that ends or adds a session saves it."
        case .beforeSwitchOn:
            "it is from before Save to Health was switched on."
        case .ownWorkout:
            "a workout Blocwerk saved for another account or instance covers this time."
        }
    }
}
