import Foundation

/// What the people who run a gym do to its sections. A refusal is thrown in the instance's words (`APIError.rejected`).
protocol SectionManaging: Sendable {
    /// The gym's closed sections, by name; nil from an instance that takes no changes from the app.
    func closedSections(of gymId: UUID) async throws -> [SectionName]?
    func addSection(_ name: String, to gymId: UUID) async throws -> SectionName
    func rename(_ sectionId: UUID, in gymId: UUID, to name: String) async throws
    func setClosed(_ sectionId: UUID, in gymId: UUID, closed: Bool) async throws
    /// The section was set anew: every boulder there goes to the archive.
    func reset(_ sectionId: UUID, in gymId: UUID) async throws
    func undoReset(_ reset: SectionLastReset, of sectionId: UUID, in gymId: UUID) async throws -> SectionBringBack
}
