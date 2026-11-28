import Foundation

/// A preference of the profile, to attach an error sentence to.
enum ProfileField: Hashable, Sendable {
    case displayName
    case homeWall
    case gradeScale
    case notifications
    case avatar
    case apple
}
