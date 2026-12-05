import Foundation

/// The body of a refused scan call: a sentence and, for an invalid manifest or a commit too early, the details.
struct ScanRefusal: Decodable, Equatable, Sendable {
    var message: String?
    var problems: [String]?

    static func read(_ data: Data) -> ScanRefusal? {
        try? JSONDecoder().decode(ScanRefusal.self, from: data)
    }
}
