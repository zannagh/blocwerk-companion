import Foundation

/// What a recovery code looks like, as the instance prints it: 16 characters in groups of four, without the ones that
/// are easily taken for another.
enum RecoveryCode {
    static let length = 16
    static let alphabet = Set("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
    /// What somebody reads who typed something that cannot be one.
    static let sentence = "A recovery code has 16 characters. 0, O, 1, I and L never appear in it."

    /// What was typed, without spaces and dashes and in capitals; nil when it cannot be a recovery code.
    static func read(_ typed: String) -> String? {
        let code = typed.filter { !$0.isWhitespace && !$0.isPunctuation }.uppercased()
        return code.count == length && code.allSatisfy(alphabet.contains) ? code : nil
    }
}
