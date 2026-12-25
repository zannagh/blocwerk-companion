/// The sentences of "Copy look".
extension HoldEditorText {
    /// Above this many ticked parts they are not named: the row has no room for them.
    private static let namedParts = 2

    /// What the Copy tool asks for; `source` is nil until a hold is tapped to copy from.
    static func copyHint(_ parts: Set<LookPart>, source: EditedHold?) -> String {
        guard !parts.isEmpty else {
            return "Choose what to copy."
        }
        guard let source else {
            return "Tap the hold to copy from."
        }
        guard parts.count <= namedParts else {
            return "Copying \(name(source)). Tap holds."
        }
        let what = LookPart.allCases.filter(parts.contains).map(partWord).joined(separator: " and ")
        return "Copying \(what) of \(label(source)). Tap holds."
    }

    /// The ticked parts, as VoiceOver hears them.
    static func ticked(_ parts: Set<LookPart>) -> String {
        parts.isEmpty ? "Nothing" : LookPart.allCases.filter(parts.contains).map(partWord).joined(separator: ", ")
    }

    private static func partWord(_ part: LookPart) -> String {
        part == .kind ? "kind" : part.title.lowercased()
    }
}
