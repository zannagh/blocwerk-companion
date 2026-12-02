import Foundation

/// The 1 to 10 effort scale, with the words Apple's workout effort score uses.
enum EffortScale {
    static let range = 1...10

    static func word(for rating: Int) -> String {
        switch rating {
        case ...3: "Easy"
        case 4...6: "Moderate"
        case 7...8: "Hard"
        default: "All Out"
        }
    }

    /// `7 · Hard`.
    static func title(_ rating: Int) -> String {
        "\(rating) · \(word(for: rating))"
    }

    /// What VoiceOver says for a rating.
    static func spoken(_ rating: Int) -> String {
        "Effort \(rating) of \(range.upperBound), \(word(for: rating))"
    }
}
