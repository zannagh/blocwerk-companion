import Foundation

/// One of the reader's suggestions of a gym, as `GET /api/v1/gyms/requests` lists them.
struct GymSuggestion: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let address: String
    var website: String?
    let relation: GymRelation
    let reason: String
    let status: GymClaimStatus
    let createdAt: Date
    /// What the app admin wrote with the answer.
    var answer: String?
    /// The gym it became.
    var gymId: UUID?

    /// As the web's suggestion page says it.
    var statusWords: String {
        switch status {
        case .approved: "Added"
        case .declined: "Not added"
        case .withdrawn: "Taken back"
        case .pending: "Waiting for an answer"
        }
    }
}

/// What `POST /api/v1/gyms/requests` takes.
struct GymSuggestionDraft: Encodable, Equatable, Sendable {
    let name: String
    /// Street and town, or only the town.
    let address: String
    let website: String
    let relation: GymRelation
    let reason: String
}
