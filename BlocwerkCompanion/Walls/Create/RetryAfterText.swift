import Foundation

/// "Try again in N min." from a `Retry-After` header given in seconds.
enum RetryAfterText {
    /// The server's refusal with the wait in it: its own "Try again later." becomes the wait, or the wait is added.
    static func refusal(_ message: String?, header: String?) -> String {
        let wait = sentence(header)
        guard let message, !message.isEmpty else {
            return "Too many requests. \(wait)"
        }
        let later = "Try again later."
        if message.hasSuffix(later) {
            return String(message.dropLast(later.count)) + wait
        }
        return "\(message) \(wait)"
    }

    static func sentence(_ header: String?) -> String {
        guard let seconds = header.flatMap({ Int($0.trimmingCharacters(in: .whitespaces)) }), seconds > 0 else {
            return "Try again later."
        }
        let minutes = (seconds + 59) / 60
        return "Try again in \(minutes) min."
    }
}
