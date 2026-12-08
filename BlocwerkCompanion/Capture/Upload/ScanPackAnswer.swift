import Foundation

/// The instance's answer to a pack: every file of it the instance holds.
struct ScanPackAnswer: Decodable, Sendable {
    var received: [String]

    static func read(_ data: Data) -> ScanPackAnswer? {
        try? JSONDecoder().decode(ScanPackAnswer.self, from: data)
    }
}
