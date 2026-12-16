import Foundation

/// How a scan's result was placed and how good that is (the server's `ScanPlacementReport`). Warnings and tips are short
/// codes; `ScanPlacementWords` says them. Only what the app shows is read.
struct ScanPlacementReport: Codable, Hashable, Sendable {
    let method: String
    let grade: String
    let warnings: [String]?
    let tips: [String]?
}
