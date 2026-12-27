/// What a signed-out visitor tapped that needs an account.
enum VisitorAction: CaseIterable, Sendable {
    case log, comment, vote, rate, video, save, style

    /// What the account is for, after "Create an account or sign in to".
    var words: String {
        switch self {
        case .log: "log this climb"
        case .comment: "comment"
        case .vote: "vote on the grade"
        case .rate: "rate this boulder"
        case .video: "add a beta video"
        case .save: "save this boulder"
        case .style: "say what it is like"
        }
    }

    /// The pill's text; on a public wall an account is not enough to take part.
    static func text(_ action: VisitorAction, onWall: Bool) -> String {
        let text = "Create an account or sign in to \(action.words)."
        return onWall ? "\(text) The wall's admins then let you in." : text
    }
}
