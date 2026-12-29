import Foundation

/// The merge and split tools' sentences.
enum HoldToolsText {
    static let mergeLabel = "Join two"
    static let splitLabel = "Cut in two"
    static let undoLabel = "Undo join or cut"
    static let pickSecond = "Tap the second hold, the one that is really the same hold."
    static let draw = "Draw the cut across the hold with one finger."
    static let saveFirst = "Save or discard the changes on this photo first: joining and cutting are saved at once."

    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    static func linkQuestion(_ count: Int) -> String {
        "The hold is linked to \(plural(count, "hold")) on a neighbouring photo. Which part is that hold?"
    }

    static func mergeSummary(_ preview: HoldMergePreview, first: UUID, second: UUID, boulders: Bool = true) -> String {
        let a = preview.boulderCount(of: first)
        let b = preview.boulderCount(of: second)
        var text = "The holds become one"
        if boulders {
            text += "; \(plural(a + b, "boulder")) use them"
            if preview.bouldersOnBoth > 0 {
                text += " (\(preview.bouldersOnBoth) both)"
            }
        }
        text += "."
        if preview.bridged {
            text += " They do not touch, so the outline bridges the gap."
        }
        return text
    }

    static func merged(_ result: HoldToolResult, boulders: Bool = true) -> String {
        boulders ? "Holds joined; \(plural(result.movedBoulders, "boulder")) moved onto the hold that stays." : "Holds joined."
    }

    static func split(_ result: HoldToolResult, boulders: Bool = true) -> String {
        guard boulders else {
            return "Hold cut in two."
        }
        return "Hold cut in two; \(plural(result.movedBoulders, "boulder")) moved to the smaller part"
            + (result.flaggedForReview > 0 ? ", \(result.flaggedForReview) marked for review." : ".")
    }

    /// Every few points of a drawn stroke: enough for the cut, small enough to send.
    static func thinned(_ stroke: [NormalizedPoint], max: Int = 64) -> [NormalizedPoint] {
        guard stroke.count > max, let last = stroke.last else {
            return stroke
        }
        let step = Double(stroke.count - 1) / Double(max - 1)
        return (0..<(max - 1)).map { stroke[Int((Double($0) * step).rounded(.down))] } + [last]
    }
}
