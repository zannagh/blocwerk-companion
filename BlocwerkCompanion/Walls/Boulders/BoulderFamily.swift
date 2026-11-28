import Foundation

/// A boulder's row in the list together with its published variants (the server's `BoulderFamilyRow`).
struct BoulderFamily: Hashable, Sendable {
    let variantCount: Int
    /// "6A–6C", one grade, or nil.
    let gradeRange: String?
    /// The easiest scored grade of the family, 0 without one.
    let lowestScore: Int
    let grades: [String?]
    let variantNames: [String]
    let variantIds: [UUID]
}
