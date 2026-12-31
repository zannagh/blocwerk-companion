/// The question of a disputed grade, in Font.
struct AttentionGrade: Codable, Equatable, Sendable {
    let lap: Int
    let setGrade: String
    let moveTo: String
}
