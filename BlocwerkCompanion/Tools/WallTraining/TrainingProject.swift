import Foundation

/// `GET /api/v1/me/wall-training/projects/{id}`: the project page's facts and its source statement.
struct TrainingProject: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let title: String
    /// `Draft`, `Confirmed` or `Withdrawn`.
    let state: String
    /// `Pending`, `Running`, `Done` or `Failed`.
    let detection: String
    let imageWidth: Int
    let imageHeight: Int
    let createdAt: Date
    let blurry: Bool
    let similar: [TrainingSimilar]
    let rights: TrainingRights
    /// What the statement still lacks before confirming; nil when complete.
    let rightsMissing: String?
    /// The statement the owner ticks.
    let statement: String
    let openLicences: [String]
    var statementVersion: Int? = nil

    var isDraft: Bool {
        state == "Draft"
    }

    var isWithdrawn: Bool {
        state == "Withdrawn"
    }

    /// "4032 × 3024 pixels · Draft", as the web's facts line.
    var facts: String {
        "\(imageWidth) × \(imageHeight) pixels · \(state)"
    }
}
