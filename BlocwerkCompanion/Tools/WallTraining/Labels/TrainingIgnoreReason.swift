import Foundation

/// Why a part of a training photo is left out, as the web's area editor words it.
enum TrainingIgnoreReason: String, Codable, CaseIterable, Hashable, Sendable {
    case other = "Other"
    case person = "Person"
    case mat = "Mat"
    case farWall = "FarWall"
    case blurred = "Blurred"

    var title: String {
        switch self {
        case .person: "a person"
        case .mat: "a mat"
        case .farWall: "another wall"
        case .blurred: "blurred"
        case .other: "other"
        }
    }
}
