import Foundation

/// A current boulder that uses a finding's hold.
struct LookOverFindingBoulder: Decodable, Equatable, Sendable {
    let id: UUID
    var name = ""
    var needsReview = false

    private enum CodingKeys: String, CodingKey {
        case id, name, needsReview
    }

    init(id: UUID, name: String = "") {
        self.id = id
        self.name = name
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        needsReview = try c.decodeIfPresent(Bool.self, forKey: .needsReview) ?? false
    }
}
