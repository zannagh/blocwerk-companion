import Foundation

/// One of a gym's own grades as a form offers it, the easiest first.
struct GradeLevel: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let from: String
    let to: String?
    /// The grade a boulder counts as that has only the level.
    let countsAs: String

    /// "5 to 6A", or "at least 7B" for an open top level, in the reader's scale.
    static func range(from: String, to: String?, usesFont: Bool) -> String {
        let low = GradeScale.label(from, usesFont: usesFont)
        guard let to else {
            return "at least \(low)"
        }
        let high = GradeScale.label(to, usesFont: usesFont)
        return low == high ? low : "\(low) to \(high)"
    }
}
