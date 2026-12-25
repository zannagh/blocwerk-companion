/// The Layers sheet's words.
extension HoldEditorText {
    /// How many holds the panel has. A part without any is left out.
    static func holdCount(_ holds: [EditedHold]) -> String {
        guard !holds.isEmpty else {
            return "No holds yet"
        }
        let feet = holds.count(where: \.isFoot)
        let hands = holds.count - feet
        let uncoloured = holds.count(where: \.isUncoloured)
        let parts = [
            (hands, hands == 1 ? "hand hold" : "hand holds"), (feet, feet == 1 ? "foot hold" : "foot holds"),
            (uncoloured, "without a colour"),
        ]
        return parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
    }
}
