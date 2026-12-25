import UIKit

/// One step of the usage colours: the holds with at least `from` boulders, up to the next step. The editor and the wall
/// view share them; the colour gets lighter with use, so it also reads without colour vision.
struct UsageStep {
    let key: String
    let from: Int
    let name: String
    let word: String
    let color: UIColor

    static let all = [
        UsageStep(key: "u0", from: 0, name: "Never", word: "never used", color: EditorHighlight.rgb(0xFF, 0xFF, 0xFF)),
        UsageStep(key: "u1", from: 1, name: "1", word: "used by 1 boulder", color: EditorHighlight.rgb(0x8F, 0x7B, 0xEA)),
        UsageStep(key: "u2", from: 2, name: "2–3", word: "used by 2 or 3 boulders", color: EditorHighlight.rgb(0xD9, 0x5F, 0xB0)),
        UsageStep(key: "u4", from: 4, name: "4–5", word: "used by 4 or 5 boulders", color: EditorHighlight.rgb(0xFF, 0x8A, 0x5C)),
        UsageStep(key: "u6", from: 6, name: "6+", word: "used by 6 or more boulders", color: EditorHighlight.rgb(0xFF, 0xE6, 0x80)),
    ]

    /// The last step the count reaches.
    static func of(_ count: Int) -> UsageStep {
        all.last { $0.from <= count } ?? all[0]
    }

    /// Never used: a dashed outline; used: the hold itself has the colour.
    var look: HighlightLook {
        HighlightLook(color: color, dash: from == 0 ? [2, 3] : [], sign: nil, painted: from > 0)
    }
}
