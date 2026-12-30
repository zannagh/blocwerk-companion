import Foundation

/// A preference of the profile, to attach an error sentence to.
enum ProfileField: Hashable, Sendable {
    case displayName
    case home
    case gradeScale
    case gymGrades
    case notifications
    case publicSharing
    case gymSharing
    case avatar
    case apple
}
