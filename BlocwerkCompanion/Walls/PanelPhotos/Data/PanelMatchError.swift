import Foundation

/// Why photos could not be compared. It is logged; the reader sees the plain order instead.
enum PanelMatchError: Error, Equatable {
    case unreadable
    case tooSmall(Int)
    case missingReferences
    case tooSlow
}
