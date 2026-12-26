/// How the hold editor is opened from the training page: as it is, or with the holds not checked yet highlighted.
enum TrainingEditorOpening: Identifiable {
    case edit, unchecked

    var id: Self { self }

    var highlight: HighlightKey? {
        self == .unchecked ? .unchecked : nil
    }
}
