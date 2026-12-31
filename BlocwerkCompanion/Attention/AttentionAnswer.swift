/// An answer the app gives itself.
enum AttentionAnswer: Sendable {
    case approve
    case approveAsGuest
    case decline
    case declineAndBlock
    case moveGrade
    case keepGrade

    var joinDecision: JoinRequestDecision? {
        switch self {
        case .approve: .approve
        case .approveAsGuest: .approveAsGuest
        case .decline: .decline
        case .declineAndBlock: .declineAndBlock
        case .moveGrade, .keepGrade: nil
        }
    }
}
