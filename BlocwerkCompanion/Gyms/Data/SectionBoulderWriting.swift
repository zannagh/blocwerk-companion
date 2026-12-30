import Foundation

/// Adding, changing and archiving the boulders of a gym's section. A refusal is thrown in the instance's words
/// (`APIError.rejected`). Offered only by what the instance says the reader may do.
protocol SectionBoulderWriting: Sendable {
    /// Boulders there now that could be the same one: this colour, at most one grade away.
    func similar(grade: String?, levelId: UUID?, holdColor: String, in sectionId: UUID, of gymId: UUID) async throws -> [SectionBoulder]
    /// Adds a boulder, once for each `clientRequestId`.
    func add(_ boulder: SectionBoulderInput, to sectionId: UUID, in gymId: UUID) async throws -> SectionBoulder
    func change(_ boulderId: UUID, in gymId: UUID, to boulder: SectionBoulderInput) async throws
    func setArchived(_ boulderId: UUID, in gymId: UUID, archived: Bool) async throws
    /// Brings back all that is gone because of whoever marked this one as gone.
    func bringBackAll(with boulderId: UUID, in gymId: UUID) async throws -> SectionBringBack
    /// Sets the reader's whole vote on what the boulder is like; an empty one takes it back.
    func say(_ choice: SectionStyleChoice, about boulderId: UUID, in gymId: UUID) async throws -> SectionStyleAnswer
    /// Sets all that the gym does not show of what climbers named; an empty choice shows everything again.
    func hide(_ choice: SectionStyleChoice, on boulderId: UUID, in gymId: UUID) async throws -> SectionHiddenAnswer
}
