import Foundation

extension MarkAction {
    /// Worth offering notifications after: a comment, a logged send or flash, or a boulder set. Its setter or the
    /// commenter may want to hear back.
    var offersNotifications: Bool {
        switch self {
        case .addComment, .createBoulder:
            true
        case .logAttempt(let type, _, _, _, _):
            type != .attempt
        default:
            false
        }
    }
}
