import Foundation

/// Says that a climb was not saved, or, when the answer was lost on the way, that nobody can tell. The pick stays, and the
/// same tap again is safe either way.
enum GradeLogError {
    static func message(for error: any Error, saving climb: String, type: AscentType) -> String {
        let again = "tap \(type.rawValue) again"
        if mayHaveArrived(error) {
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

    /// The request may have reached the instance: its answer was lost, broken, or a server error.
    private static func mayHaveArrived(_ error: any Error) -> Bool {
        switch error {
        case let error as URLError: [.timedOut, .networkConnectionLost, .cancelled, .badServerResponse].contains(error.code)
        case APIError.status(let status): status >= 500
        default: error is DecodingError
        }
    }
}
