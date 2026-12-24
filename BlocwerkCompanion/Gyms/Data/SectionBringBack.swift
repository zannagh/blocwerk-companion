import Foundation

/// What came of bringing several boulders back at once.
struct SectionBringBack: Codable, Equatable, Sendable {
    let broughtBack: Int
    /// They stay in the archive: the section is full.
    let left: Int

    /// "3 boulders brought back."
    var said: String {
        "\(SectionSet.count(broughtBack)) brought back." + (left > 0 ? " \(left) did not fit: the section is full." : "")
    }
}
