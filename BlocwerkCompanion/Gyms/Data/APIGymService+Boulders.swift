import Foundation

extension APIGymService {
    func similar(grade: String?, levelId: UUID?, holdColor: String, in sectionId: UUID, of gymId: UUID) async throws -> [SectionBoulder] {
        try await client.getDocument(GymPaths.similar(grade: grade, levelId: levelId, holdColor: holdColor, in: sectionId, of: gymId))
    }

    func add(_ boulder: SectionBoulderInput, to sectionId: UUID, in gymId: UUID) async throws -> SectionBoulder {
        try await client.worded("POST", GymPaths.boulders(of: sectionId, in: gymId, archived: false), body: boulder)
    }

    func change(_ boulderId: UUID, in gymId: UUID, to boulder: SectionBoulderInput) async throws {
        try await client.wordedAction("PUT", GymPaths.boulder(boulderId, in: gymId), body: boulder)
    }

    func setArchived(_ boulderId: UUID, in gymId: UUID, archived: Bool) async throws {
        try await client.wordedAction("POST", GymPaths.boulder(boulderId, in: gymId) + (archived ? "/archive" : "/bring-back"))
    }

    func bringBackAll(with boulderId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        try await client.worded("POST", GymPaths.boulder(boulderId, in: gymId) + "/bring-back-all")
    }

    func say(_ choice: SectionStyleChoice, about boulderId: UUID, in gymId: UUID) async throws -> SectionStyleAnswer {
        try await client.worded("PUT", GymPaths.boulder(boulderId, in: gymId) + "/styles", body: choice)
    }

    func hide(_ choice: SectionStyleChoice, on boulderId: UUID, in gymId: UUID) async throws -> SectionHiddenAnswer {
        try await client.worded("PUT", GymPaths.boulder(boulderId, in: gymId) + "/styles/hidden", body: choice)
    }
}
