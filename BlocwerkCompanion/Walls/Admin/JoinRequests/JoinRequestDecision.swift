/// What an admin does with a request, by the word the instance takes.
enum JoinRequestDecision: String, Encodable, Sendable {
    case approve
    case approveAsGuest
    case decline
    case declineAndBlock
}
