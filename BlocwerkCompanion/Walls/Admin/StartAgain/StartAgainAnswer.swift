/// `GET /api/v1/walls/{w}/start-again`.
struct StartAgainAnswer: Decodable, Sendable {
    /// Nil: not offered for this wall.
    let offer: StartAgainOffer?
}
