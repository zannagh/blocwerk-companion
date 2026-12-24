import Foundation

/// The sentence for a change to a section or its boulders that failed: the instance's own words where it has some.
enum SectionChangeError {
    /// `failed` is what did not happen, as a sentence without its full stop.
    static func message(for error: any Error, failed: String) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(429), APIError.rateLimited: "\(failed): too many requests. Wait a moment and try again."
        case is APIError: "\(failed): the instance refused it."
        case is DecodingError: "The instance sent data this app cannot read. Update the app."
        default: "\(failed). Check your connection and try again."
        }
    }
}
