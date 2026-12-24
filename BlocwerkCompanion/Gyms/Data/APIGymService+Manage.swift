import Foundation

extension APIGymService {
    func closedSections(of gymId: UUID) async throws -> [SectionName]? {
        try await client.getOptional(GymPaths.sections(gymId) + "/closed")
    }

    func addSection(_ name: String, to gymId: UUID) async throws -> SectionName {
        try await client.worded("POST", GymPaths.sections(gymId), body: ["name": name])
    }

    func rename(_ sectionId: UUID, in gymId: UUID, to name: String) async throws {
        try await client.wordedAction("PUT", GymPaths.section(sectionId, in: gymId), body: ["name": name])
    }

    func setClosed(_ sectionId: UUID, in gymId: UUID, closed: Bool) async throws {
        try await client.wordedAction("POST", GymPaths.section(sectionId, in: gymId) + (closed ? "/close" : "/open"))
    }

    func reset(_ sectionId: UUID, in gymId: UUID) async throws {
        try await client.wordedAction("POST", GymPaths.section(sectionId, in: gymId) + "/reset")
    }

    func undoReset(_ reset: SectionLastReset, of sectionId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        try await client.worded("POST", GymPaths.section(sectionId, in: gymId) + "/undo-reset", body: ["at": reset.at])
    }
}
