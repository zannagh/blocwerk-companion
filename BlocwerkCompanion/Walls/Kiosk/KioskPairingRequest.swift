import Foundation

/// The body of a tablet's approval: the six digits it shows, as typed (the instance trims them).
struct KioskPairingRequest: Encodable, Equatable, Sendable {
    let code: String
}
