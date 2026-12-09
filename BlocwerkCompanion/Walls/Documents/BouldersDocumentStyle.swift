import Foundation

/// A style of the wall's own, as the `boulders` document lists it in `wallStyles` (the server's `BouldersDocumentStyle`).
struct BouldersDocumentStyle: Codable, Hashable, Sendable {
    /// The name the boulders' `styles` use.
    let name: String
    /// Its `BoulderStyle` bit (from 65536), for a create or revise.
    let flag: Int
    /// Not offered for tagging or browsing; a boulder that has it keeps it.
    let hidden: Bool
}
