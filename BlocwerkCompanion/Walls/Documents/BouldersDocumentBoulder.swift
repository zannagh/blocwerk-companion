import Foundation

/// One boulder of a `boulders` document.
struct BouldersDocumentBoulder: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let name: String
    let grade: String?
    let generation: Int
    /// True for a draft (members and setters only); absent otherwise.
    let draft: Bool?
    let isHistoric: Bool
    let isArchived: Bool
    let createdAt: Date
    let publishedAt: Date?
    /// The byline: the setters, else the creator, else the placeholder name.
    let setBy: String
    let noMatch: Bool
    let kickboardFootholdsOn: Bool
    let handsFollowFeet: Bool
    let footColorOnly: String?
    let stats: BouldersDocumentStats
    let holds: [BouldersDocumentHold]
    let customRule: String?
    let styles: [String]?
    let parentBoulderId: UUID?
    let holdType: String?
    let holdTypes: [String]?
    /// For a circuit, the grades of two, three and more laps, `grade` being the one of one lap; absent otherwise.
    var lapGrades: [String]? = nil

    var isDraft: Bool {
        draft == true
    }
}
