import Foundation

/// The hold editor's sentences.
enum HoldEditorText {
    static let switchQuestion = "Unsaved hold changes on this panel will be discarded. Switch anyway?"
    static let leaveQuestion = "Unsaved hold changes on this panel will be discarded. Leave anyway?"

    private static let savedStart = "Hold changes saved."

    private static let savedSoFarStart = "Saved so far:"

    /// Of the notices only these say that something went well; the others say why nothing happened.
    static func isSaved(_ notice: String) -> Bool {
        notice.hasPrefix(savedStart) || notice.hasPrefix(savedSoFarStart)
    }

    static func saved(retired: [RetiredBoulder], restored: Int = 0) -> String {
        [savedStart, lost(retired), restored > 0 ? back(restored) : nil].compactMap(\.self).joined(separator: " ")
    }

    /// After a save that stopped later: the boulders its marks taken back brought back.
    static func savedSoFar(restored: Int) -> String {
        "\(savedSoFarStart) \(back(restored))"
    }

    private static func back(_ restored: Int) -> String {
        restored == 1 ? "1 boulder is no longer historic." : "\(restored) boulders are no longer historic."
    }

    private static func lost(_ retired: [RetiredBoulder]) -> String? {
        guard !retired.isEmpty else {
            return nil
        }
        let names = retired.map(\.name).joined(separator: ", ")
        let who = retired.count == 1 ? "1 boulder lost a hold and is" : "\(retired.count) boulders lost a hold and are"
        return "\(who) historic now: \(names)."
    }

    /// After a discard, when the save before it got no answer and the panel cannot be read.
    static let mayHaveArrived = "Your last save may have arrived. The holds are read again once there is a connection."

    /// After the instance's reason for refusing a save, when the panel could not be read to see what has changed.
    static let notReadAgain = "The holds could not be read again."

    static let selectionGone = "The hold you picked is no longer on this panel: it was removed or merged meanwhile."

    /// After a save that had changes for holds somebody else removed: which ones, by name, the others by their number.
    static func gone(_ holds: [EditedHold]) -> String {
        let unnamed = holds.filter { $0.name == nil }.count
        var list = holds.compactMap(\.name)
        if unnamed > 0 {
            list.append(unnamed == 1 ? "1 hold without a name" : "\(unnamed) holds without a name")
        }
        let who = list.count == 1 ? list[0] : list.dropLast().joined(separator: ", ") + " and " + list[list.count - 1]
        return who + (holds.count == 1
            ? " was removed by someone else meanwhile, so your change to it is gone."
            : " were removed by someone else meanwhile, so your changes to them are gone.")
    }

    /// After a save that found holds changed by someone else meanwhile (a 409), or edits that clashed with such changes.
    static func changedMeanwhile(stale: Int, clashes: Int) -> String {
        var text = stale == 0 ? "" : "\(stale == 1 ? "1 hold was" : "\(stale) holds were") changed by someone else meanwhile. "
            + "Their changes are kept and yours are put on top; save again to send yours."
        if clashes > 0 {
            text += (text.isEmpty ? "" : " ") + "Where you both changed the same thing (\(clashes == 1 ? "1 hold" : "\(clashes) holds")), "
                + "their value is kept."
        }
        return text
    }

    /// What the walk through the bright holds says before its first step.
    static func beforeWalk(_ count: Int, word: String) -> (first: String, second: String) {
        ("\(count == 1 ? "1 hold" : "\(count) holds") \(word)", count == 0 ? "Nothing is left to look at" : "Go through them one by one")
    }

    /// The hold's own name, or what it is.
    static func name(_ hold: EditedHold) -> String {
        hold.name ?? title(hold)
    }

    /// The picked hold's colour and what it is for, e.g. "Red hand hold".
    static func title(_ hold: EditedHold) -> String {
        let kind = hold.isFoot ? "foot hold" : "hand hold"
        guard let color = hold.color else {
            return kind.prefix(1).uppercased() + kind.dropFirst()
        }
        return "\(HoldPalette.displayName(color)) \(kind)"
    }

    /// The card's line: what a named hold is, that it is virtual, how many boulders use it, and that it was changed on the
    /// wall (with the next save, or said before) or that this is taken back; and the hold it sits on.
    static func about(_ hold: EditedHold, uses count: Int?, mark: HoldMark = .none, on lower: EditedHold? = nil) -> String? {
        let parts = [
            hold.name == nil ? nil : title(hold), hold.isVirtual ? "Virtual" : nil, count.map(uses), mark.words,
            lower.map { "Sits on \(label($0))" },
        ].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// A hold inside a sentence.
    static func label(_ hold: EditedHold) -> String {
        hold.name ?? hold.color.map { "the \(HoldPalette.displayName($0).lowercased()) hold" } ?? "a hold without a colour"
    }

    static func base(_ hold: EditedHold, lower: EditedHold?) -> String {
        lower.map(label) ?? (hold.base == .undecided ? "Decided when you save" : "The wall")
    }

    static let basePrompt = "Tap the hold it sits on."
    static let baseRefused = "That hold sits on this one. Tap another hold."
    static let baseGone = "A hold you put another one on was removed by someone else meanwhile, so that change is gone."

    static func uses(_ count: Int) -> String {
        count == 0 ? "No boulder uses it" : count == 1 ? "Used by 1 boulder" : "Used by \(count) boulders"
    }

    static func saveLabel(_ count: Int) -> String {
        count == 1 ? "Save 1 change" : "Save \(count) changes"
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not edit the holds of this wall."
        // The instance says why when a hold or panel is gone; a bare 404 is a wall this account cannot edit, or an
        // instance without the hold editor for the app.
        case APIError.status(404): "This panel's holds cannot be edited from the app: it is not on a wall you edit, or the instance is too old for it."
        case APIError.rateLimited: "Not saved: too many requests at once. Wait a moment, then save again."
        case APIError.unauthorized: "This device was signed out. Sign in again to edit holds."
        default: "Not saved: the instance could not be reached. Try again; nothing is saved twice."
        }
    }
}
