import Foundation

/// A boulder's row in the list together with its published variants (the server's `BoulderFamilyRow`).
struct BoulderFamily: Hashable, Sendable {
    let variantCount: Int
    /// "6A–6C", one grade, or nil.
    let gradeRange: String?
    /// The easiest scored one-lap grade of the family, 0 without one.
    let lowestScore: Int
    /// The members' grades, a circuit's lap grades included.
    let grades: [String?]
    let variantNames: [String]
    let variantIds: [UUID]
    /// The row's tag when a member is climbed in laps: "circuit", the one variant that is, or how many are.
    let circuit: String?
    /// The names of the variants that are climbed in laps.
    let circuitVariants: [String]
}
