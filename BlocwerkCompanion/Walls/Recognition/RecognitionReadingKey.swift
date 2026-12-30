/// What the live view reads for: another model, or the app's return, starts the reading anew.
struct RecognitionReadingKey: Equatable {
    let model: ObjectIdentifier?
    let isActive: Bool
}
