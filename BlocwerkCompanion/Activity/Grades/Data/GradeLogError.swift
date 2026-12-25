import Foundation

/// Says that a climb was not saved, or, when the answer was lost on the way, that nobody can tell. The pick stays, and the
/// same tap again is safe either way.
enum GradeLogError {
    static func message(for error: any Error, saving climb: String, type: AscentType, mayHaveArrived: Bool) -> String {
        let again = "tap \(type.rawValue) again"
        if mayHaveArrived {
            return "No answer came, so \(climb) may not be saved. Please \(again): it won't count twice."
        }
        switch error {
        case APIError.rejected(let message):
            return "\(climb) was not saved. \(message)"
        case APIError.rateLimited:
            return "\(climb) was not saved: too many requests. Wait a moment and \(again)."
        case is APIError:
            return "\(climb) was not saved: the instance refused it."
        default:
            return "\(climb) was not saved. Check your connection and \(again)."
        }
    }

    /// Undo took the climb out of the queue, but its first try got no answer.
    static func undoneUnclear(_ climb: String) -> String {
        "\(climb) is not sent any more. The first try got no answer, so it may be logged already: please look at your climbs."
    }

    /// The instance said no to this climb or to who sends it. Such a climb is not kept: it would be refused again.
    static func isRefusal(_ error: any Error) -> Bool {
        switch error {
        case APIError.rejected, APIError.unauthorized: true
        case APIError.status(let status): [400, 403, 404].contains(status)
        default: false
        }
    }

    /// Whether the instance may have what was sent: this try's answer was lost, broken or a server error, or an earlier
    /// try's was. Only a refusal of the climb or session itself settles that: one the instance had would have been its
    /// answer.
    static func mayHaveArrived(_ error: any Error, before earlier: Bool) -> Bool {
        switch error {
        case APIError.rejected: false
        case let error as URLError: [.timedOut, .networkConnectionLost, .cancelled, .badServerResponse].contains(error.code)
            || earlier
        case APIError.status(let status): status >= 500 || earlier
        default: error is DecodingError || earlier
        }
    }
}
