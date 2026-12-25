/// The sentences about directions and taken-back marks.
extension HoldEditorText {
    static let pullPrompt = "Drag from the hold the way it is pulled."
    static let squeezePrompt = "Drag across the hold from thumb to fingers."

    /// What taking a "Changed" mark back does with the next save.
    static let markTakenBack = "The mark is taken back when you save. "
        + "Boulders that became historic by it come back if all their holds are fine."

    static func takenBackNotice(_ hold: EditedHold) -> String {
        let name = hold.name.map { "“\($0)”" } ?? label(hold)
        return "\(name.prefix(1).uppercased())\(name.dropFirst()): \(markTakenBack)"
    }

    /// After a save that brought historic boulders back.
    static func restored(_ count: Int) -> String {
        count == 1 ? "1 boulder is back." : "\(count) boulders are back."
    }
}
