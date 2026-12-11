import Foundation

/// How much of the Wall Training quota the owner uses.
struct TrainingUsage: Codable, Hashable, Sendable {
    let projects: Int
    let maxProjects: Int
    let bytes: Int64
    let maxBytes: Int64

    /// "1 of 100 projects, 2 of 2048 MB", as the web's list says it.
    var text: String {
        "\(projects) of \(maxProjects) projects, \(bytes / 1_048_576) of \(maxBytes / 1_048_576) MB"
    }
}
