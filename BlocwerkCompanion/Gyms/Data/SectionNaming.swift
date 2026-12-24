import Foundation

/// How others see the reader in a gym's section.
enum SectionNaming: String, Codable, Sendable {
    case named = "Named"
    case madeUp = "MadeUp"
    case leftOut = "LeftOut"
    /// An answer this build does not know: nothing is said about it.
    case unknown

    init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        self = SectionNaming(rawValue: text) ?? .unknown
    }

    /// What is said before somebody writes here.
    var hint: String? {
        let sentence: String? = switch self {
        case .named: "Everybody who is signed in sees your comments and videos here, with your name."
        case .leftOut: "Others do not see comments and videos you add here."
        case .madeUp:
            "Everybody who is signed in reads your comments here, under a made-up name. Videos you add are shown to you alone."
        case .unknown: nil
        }
        return sentence.map { "\($0) Change this under Profile > Account." }
    }
}
