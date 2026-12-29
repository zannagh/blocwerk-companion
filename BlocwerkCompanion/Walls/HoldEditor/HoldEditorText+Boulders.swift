import Foundation

/// The sentences about the boulders that an edit touches.
extension HoldEditorText {
    /// Above this many boulders only their number is said, as on the web.
    private static let namedBoulders = 5

    static func removalTitle(_ hold: EditedHold) -> String {
        "Remove \(quoted(hold))?"
    }

    static let removalUntilSaved = "Undo or Discard takes it back until you save."

    /// What the question before removing says; where there are no boulders, only how to take it back.
    @MainActor
    static func removalMessage(_ hold: EditedHold, in model: HoldEditorModel) -> String {
        model.offers.boulders ? removalMessage(hold.copyBoulders(in: model.uses)) : removalUntilSaved
    }

    static func removalMessage(_ boulders: [HoldUse]?) -> String {
        let lost: String
        if let boulders {
            let current = boulders.filter { !$0.isHistoric }
            lost = "\(counted(current)) \(current.count == 1 ? "becomes" : "become") historic when you save."
        } else {
            lost = "\(boulderNamesUnknown) Those that do become historic when you save."
        }
        return lost + " Undo or Discard takes it back until then."
    }

    /// What a "Changed" mark does with the next save; historic boulders are flagged too.
    static func review(_ boulders: [HoldUse]?) -> String {
        guard let boulders else {
            return boulderNamesUnknown
        }
        guard !boulders.isEmpty else {
            return "No boulder uses it, so none is flagged."
        }
        return "\(counted(boulders)) \(boulders.count == 1 ? "is" : "are") flagged for review when you save."
    }

    /// What taking a mark back does to the boulders, and what it does not undo.
    static let takenBack = "The mark is taken back when you save. Historic boulders that use the hold come back if all their "
        + "holds are there and none is up for review. Other boulders it flagged stay flagged, and a pull, squeeze or product it "
        + "removed does not come back."

    static func markNotice(_ hold: EditedHold, says text: String) -> String {
        let name = quoted(hold)
        return "\(name.prefix(1).uppercased())\(name.dropFirst()): \(text)"
    }

    /// A boulder of the card's list as VoiceOver reads it; its dot says start or top.
    static func boulderSpoken(_ use: HoldUse) -> String {
        let kind: String? = switch use.kind {
        case .start: "start hold"
        case .top: "top hold"
        case .normal: nil
        }
        let grade = use.grade.flatMap { $0.isEmpty ? nil : $0 }
        let parts = [use.name, grade, kind, use.isDraft ? "draft" : nil, use.isHistoric ? "historic" : nil]
        return parts.compactMap(\.self).joined(separator: ", ")
    }

    static let boulderNamesUnknown = "Which boulders use it is not known here."

    /// A hold inside a sentence, a name of its own in quotes.
    private static func quoted(_ hold: EditedHold) -> String {
        hold.name.map { "“\($0)”" } ?? label(hold)
    }

    static func counted(_ boulders: [HoldUse]) -> String {
        let count = boulders.count == 1 ? "1 boulder" : "\(boulders.count) boulders"
        guard boulders.count <= namedBoulders else {
            return count
        }
        return "\(count) (\(boulders.map(\.name).joined(separator: ", ")))"
    }
}
