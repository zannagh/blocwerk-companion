import Foundation

/// A hold type of the wall's own, as the `boulders` document lists it in `wallHoldTypes` (the server's
/// `BouldersDocumentHoldType`).
struct BouldersDocumentHoldType: Codable, Hashable, Sendable {
    /// The name the boulders' `holdTypes` use.
    let name: String
    /// Its `BoulderHoldType` bit (from 65536); a revise sends it as `custom-<bit>`.
    let flag: Int
    /// Not offered for tagging or browsing; a boulder that has it keeps it.
    let hidden: Bool
}
