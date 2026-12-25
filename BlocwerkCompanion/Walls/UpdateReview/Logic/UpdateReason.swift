import Foundation

/// The instance's reason for a failed update, as a sentence for people. It writes them so itself; a text that is empty or
/// reads like a program's error is replaced, whatever the instance's version.
enum UpdateReason {
    static let unknown = "Something went wrong on the instance."

    static func plain(_ error: String?) -> String {
        let reason = (error ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let last = reason.last, !isTechnical(reason) else {
            return unknown
        }
        return ".!?".contains(last) ? reason : reason + "."
    }

    private static func isTechnical(_ text: String) -> Bool {
        text.count > 300 || text.contains(where: \.isNewline) || text.contains { "{}<>=;\\".contains($0) }
            || signs.contains { text.range(of: $0, options: .regularExpression) != nil }
    }

    /// Exception names, .NET's own sentences, stack traces, error codes, member names and file paths.
    private static let signs = [
        "Exception", "Object reference", "Value cannot be null", "Sequence contains", "[Ss]tack ?trace", "SQLSTATE",
        #"^[0-9A-Z]{5}: "#, #"\b0x[0-9A-Fa-f]+"#, #"\b[A-Z]\w+(\.[A-Z]\w+)+\b"#, #"\w\(\)"#, #"(^|[\s'"])/\w+/\w+"#,
    ]
}
