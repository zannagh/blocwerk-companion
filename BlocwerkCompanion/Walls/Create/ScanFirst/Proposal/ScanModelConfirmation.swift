import Foundation

/// What confirming a proposed model sends: the main surface's angle and the unsure pieces that are part of the wall. The
/// instance refuses any other member, so nothing else is ever added here.
struct ScanModelConfirmation: Encodable, Equatable, Sendable {
    let angleDeg: Int
    let keepUnsure: [String]
}
