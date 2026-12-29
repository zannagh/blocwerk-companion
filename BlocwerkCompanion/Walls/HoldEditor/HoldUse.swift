import Foundation

/// One boulder that uses a hold, as far as the hold editor has to name it.
struct HoldUse: Equatable, Sendable {
    let name: String
    let isHistoric: Bool
    /// The boulder itself; nil where only its name is made up.
    var id: UUID?
    var grade: String?
    var isDraft = false
    /// What the hold is in this boulder.
    var kind: HoldKind = .normal

    /// Whether its line in the card's list opens it; `canOpen` is whether the editor may be left now.
    func opensBoulder(_ canOpen: Bool) -> Bool {
        canOpen && id != nil
    }
}
