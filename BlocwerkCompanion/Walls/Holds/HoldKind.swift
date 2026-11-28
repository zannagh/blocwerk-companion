import Foundation

/// A hold's type in a boulder (`Start`, `Top` or a plain hold).
enum HoldKind: String, CaseIterable, Codable, Sendable {
    case normal = "Normal"
    case start = "Start"
    case top = "Top"
}
