import Foundation

/// The sentences about virtual holds: each question is a few lines, one below the other.
extension HoldToolsText {
    static let makeRealLabel = "Make it real"
    static let makeOneLabel = "Make them one"
    static let joinVirtualLabel = "Join with another virtual hold"
    static let pickVirtual = "Tap the virtual hold that is the same one."
    static let noOtherVirtual = "There is no other virtual hold on this photo."
    static let madeReal = "The hold is real now."
    static let madeOne = "The two are one hold now."
    static let joinedVirtual = "The virtual holds are joined."
    private static let forGood = "This cannot be undone."
    private static let marked = "The hold is marked as changed; no boulder is flagged."
    private static let noBoulder = "No boulder uses it."

    /// Before a hold of the photo is tapped. `boulders` are the virtual hold's, nil where they are not known.
    static func makeReal(_ boulders: [HoldUse]?) -> [String] {
        [
            "Is this hold on the photo too? Tap it, and the virtual hold takes its place and look.",
            "Otherwise it becomes a normal hold where it is.",
            keeping(boulders),
            forGood,
        ]
    }

    /// After a tap: `name` is the tapped hold's own, `kept` are the virtual hold's boulders, `moved` the tapped one's.
    static func makeOne(_ name: String?, kept: [HoldUse]?, moved: [HoldUse]?) -> [String] {
        let goes = name.map { "“\($0)”" } ?? "the hold you tapped"
        var lines = ["The virtual hold takes the place, outline, colour and type of \(goes), which goes as a hold of its own."]
        if let kept, let moved {
            lines.append(keeping(kept))
            if !moved.isEmpty {
                lines.append("\(HoldEditorText.counted(moved)) of that hold \(moved.count == 1 ? "moves" : "move") over.")
            }
        } else {
            lines.append(HoldEditorText.boulderNamesUnknown)
        }
        return lines + [marked, forGood]
    }

    /// `moved` are the boulders of the hold that goes.
    static func joinVirtual(_ moved: [HoldUse]?) -> [String] {
        let boulders = moved.map { moved in
            moved.isEmpty ? noBoulder : "\(HoldEditorText.counted(moved)) \(moved.count == 1 ? "moves" : "move") over."
        }
        return [
            "The hold you picked first stays as it is and stays virtual. The other one goes.",
            boulders ?? HoldEditorText.boulderNamesUnknown,
            forGood,
        ]
    }

    private static func keeping(_ boulders: [HoldUse]?) -> String {
        guard let boulders else {
            return HoldEditorText.boulderNamesUnknown
        }
        guard !boulders.isEmpty else {
            return noBoulder
        }
        return "\(HoldEditorText.counted(boulders)) \(boulders.count == 1 ? "keeps" : "keep") using it."
    }
}
