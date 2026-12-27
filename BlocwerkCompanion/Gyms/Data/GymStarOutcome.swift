/// How a star was sent.
enum GymStarOutcome: Equatable, Sendable {
    case done
    /// The instance has no stars: the star is hidden from now on.
    case unsupported
    /// Refused or not sent, in words.
    case failed(String)
}
