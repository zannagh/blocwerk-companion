import Foundation

/// The boulder list's rows: the active ones (historic last) and the archive.
struct BoulderListResult: Hashable, Sendable {
    let active: [BouldersDocumentBoulder]
    let archived: [BouldersDocumentBoulder]
}
