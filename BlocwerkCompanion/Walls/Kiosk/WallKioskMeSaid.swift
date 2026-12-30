/// What came of a change to the reader's place on a wall's kiosk tablet.
enum WallKioskMeSaid: Equatable {
    /// The instance has it so.
    case saved(KioskPresence)
    case refused(String)
    /// No answer came, and the instance still has it as before. With the instance's reason, where it gave one.
    case unchanged(String?)
    /// No answer to a new PIN, and there is one: the instance does not say whether it is the new one.
    case pinUnclear
    /// No answer came, and what stands could not be read either.
    case unknown(String?)

    var isSaved: Bool {
        if case .saved = self {
            return true
        }
        return false
    }

    var words: String {
        switch self {
        case .saved(let presence) where !presence.appears: "You no longer appear on this wall's kiosk."
        case .saved(let presence) where presence.hasPin: "You're on this wall's kiosk."
        case .saved: "You're on this wall's kiosk, without a PIN."
        case .refused(let reason): reason
        case .unchanged(let reason): "\(reason ?? "No answer came.") Nothing was changed. Please try again."
        case .pinUnclear:
            "No answer came. You're on this wall's kiosk with a PIN, but it may be an earlier one. Save it again to be sure."
        case .unknown(let reason):
            "\(reason ?? "No answer came.") It may or may not have been changed. Open this page again to check."
        }
    }
}
