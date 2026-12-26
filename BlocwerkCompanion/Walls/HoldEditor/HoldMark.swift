/// What is known of a hold's "Changed" mark, and what the next save does to it.
enum HoldMark {
    case none
    /// Set with the next save.
    case new
    /// On the instance.
    case saved
    /// Taken back with the next save.
    case takenBack

    var words: String? {
        switch self {
        case .none: nil
        case .new: "Changed on save"
        case .saved: "Marked as changed"
        case .takenBack: "Mark taken back on save"
        }
    }
}
