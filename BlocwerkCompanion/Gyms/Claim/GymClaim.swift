import Foundation

/// One of the reader's requests to maintain a gym, as `GET /api/v1/gyms/claims` lists them.
struct GymClaim: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let gymId: UUID
    let gymName: String
    let relation: GymRelation
    let reason: String
    let status: GymClaimStatus
    let createdAt: Date
    /// What the app admin wrote with the answer.
    let answer: String?
}

/// What the person has to do with the gym.
enum GymRelation: String, Codable, CaseIterable, Sendable {
    case climber = "Climber"
    case staff = "Staff"
    case `operator` = "Operator"

    /// As the web's form says it.
    var words: String {
        switch self {
        case .climber: "I climb there"
        case .staff: "I work there"
        case .operator: "I run it"
        }
    }
}

enum GymClaimStatus: String, Codable, Sendable {
    case pending = "Pending"
    case approved = "Approved"
    case declined = "Declined"
    case withdrawn = "Withdrawn"

    /// As the web's claim card says it.
    var words: String {
        switch self {
        case .approved: "Approved"
        case .declined: "Declined"
        case .withdrawn: "Taken back"
        case .pending: "Waiting for an answer"
        }
    }
}
