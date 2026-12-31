/// What waits for the signed-in person. Nothing is queued: an answer needs the instance.
protocol AttentionService: Sendable {
    /// Nil from an instance without the route, which then shows nothing of this.
    func list() async throws -> AttentionList?
    func count() async throws -> Int?
    /// Throws `APIError.rejected` with a sentence when the answer no longer counts.
    func answer(_ entry: AttentionEntry, _ answer: AttentionAnswer) async throws
}
