import Foundation

/// The boulder actions for a device key (`/api/v1/walls/{w}/boulders/{b}/…`). A refusal's `{ message }` is shown as
/// the instance words it; a bare 404 means the route is missing.
struct HTTPBoulderActionService: BoulderActionService {
    let client: APIClient

    func publish(_ wallId: UUID, boulderId: UUID) async throws {
        try await send("POST", path(wallId, boulderId, "publish"))
    }

    func confirmReview(_ wallId: UUID, boulderId: UUID) async throws {
        try await send("POST", path(wallId, boulderId, "confirm-review"))
    }

    func setArchived(_ wallId: UUID, boulderId: UUID, archived: Bool) async throws {
        try await send("POST", path(wallId, boulderId, archived ? "archive" : "unarchive"))
    }

    /// The revise route with only the chips' field: an absent field stays as it is.
    func setTags(_ wallId: UUID, boulderId: UUID, styles: BoulderStyleChange?, holdTypes: BoulderHoldTypeChange?) async throws {
        var body: [String: Any] = ["clientRequestId": WallPaths.id(UUID())]
        body["styles"] = styles?.value
        // Every style the app can switch off: the server keeps the boulder's others (a newer style, one it cannot read).
        body["knownStyles"] = styles?.known
        body["holdTypes"] = holdTypes?.keys
        // Likewise every hold type it can switch off: a wall's own type it cannot read stays on the boulder.
        body["knownHoldTypes"] = holdTypes?.known
        let route = "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))"
        try await sendRaw("PUT", route, body: try JSONSerialization.data(withJSONObject: body))
    }

    func proposal(_ wallId: UUID, boulderId: UUID) async throws -> GradeProposalState {
        try decode(try await send("GET", path(wallId, boulderId, "grade-proposal")))
    }

    func propose(_ wallId: UUID, boulderId: UUID, grade: String, requestId: UUID) async throws -> GradeProposalState {
        let body = ["grade": grade, "clientRequestId": WallPaths.id(requestId)]
        return try decode(try await send("POST", path(wallId, boulderId, "grade-proposal"), body: body))
    }

    func accept(_ wallId: UUID, boulderId: UUID, proposal: GradeProposal) async throws -> GradeProposalState {
        let route = path(wallId, boulderId, "grade-proposal/\(WallPaths.id(proposal.id))/accept")
        // A 409 here means the proposal changed meanwhile: nothing was applied.
        return try decode(try await send(
            "POST", route, body: ["expectedGrade": proposal.proposedGrade], conflictMeansChanged: true))
    }

    func reject(_ wallId: UUID, boulderId: UUID, proposalId: UUID) async throws -> GradeProposalState {
        try decode(try await send("POST", path(wallId, boulderId, "grade-proposal/\(WallPaths.id(proposalId))/reject")))
    }

    private func path(_ wallId: UUID, _ boulderId: UUID, _ rest: String) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/\(rest)"
    }

    private func decode(_ data: Data) throws -> GradeProposalState {
        try DocumentDecoder.decode(GradeProposalState.self, from: data)
    }
}
