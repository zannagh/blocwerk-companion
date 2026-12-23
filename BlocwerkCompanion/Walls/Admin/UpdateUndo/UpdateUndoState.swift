/// `GET /api/v1/walls/{w}/update-undo`. Both nil: there is nothing to undo.
struct UpdateUndoState: Codable, Equatable, Sendable {
    let offer: UpdateUndoOffer?
    /// Why it is not possible, in a sentence.
    let blocked: String?
}
