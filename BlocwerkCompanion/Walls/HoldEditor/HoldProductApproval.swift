/// Whether the instance's owner has let a product in.
enum HoldProductApproval: String, Decodable, Sendable {
    case approved = "Approved"
    case waiting = "Waiting"
    case rejected = "Rejected"

    /// A word this app does not know counts as approved.
    init(from decoder: any Decoder) throws {
        let word = try decoder.singleValueContainer().decode(String.self)
        self = HoldProductApproval(rawValue: word) ?? .approved
    }
}
