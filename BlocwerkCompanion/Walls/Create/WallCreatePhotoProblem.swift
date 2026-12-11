import Foundation

/// Why a picked wall photo cannot be used.
enum WallCreatePhotoProblem: Error, Equatable, Sendable {
    case unreadable
    case tooLarge

    var message: String {
        switch self {
        case .unreadable: "That photo could not be read. Pick another one."
        case .tooLarge: "The photo must be under 10 MB, even after shrinking it. Pick another one."
        }
    }
}
