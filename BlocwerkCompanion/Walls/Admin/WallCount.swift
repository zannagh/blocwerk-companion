import Foundation

/// "1 hold" or "1,204 holds", as the website counts.
enum WallCount {
    static func text(_ count: Int, _ noun: String) -> String {
        "\(count.formatted(.number.locale(Locale(identifier: "en_GB")))) \(noun)\(count == 1 ? "" : "s")"
    }
}
