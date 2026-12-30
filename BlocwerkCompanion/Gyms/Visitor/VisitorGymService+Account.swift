import Foundation

/// What needs an account: nothing is asked for it, and every change is refused.
extension VisitorGymService {
    func search(name: String, town: String) async throws -> [Gym] { [] }
    func climbedIn(limit: Int) async throws -> [Gym]? { nil }
    func mine() async throws -> [Gym]? { nil }
    func walls(of gymId: UUID) async throws -> [GymWall] { [] }
    func gradeDisputes(of sectionId: UUID, in gymId: UUID) async throws -> [GradeDispute]? { nil }
    func comments(on boulderId: UUID, in gymId: UUID) async throws -> [CommentsDocumentComment]? { nil }
    func climbs(in gymId: UUID) async throws -> [GymClimb] { [] }
    func closedSections(of gymId: UUID) async throws -> [SectionName]? { nil }

    func similar(grade: String?, levelId: UUID?, holdColor: String, in sectionId: UUID, of gymId: UUID) async throws -> [SectionBoulder] {
        []
    }

    func add(_ boulder: SectionBoulderInput, to sectionId: UUID, in gymId: UUID) async throws -> SectionBoulder {
        throw APIError.unauthorized
    }

    func change(_ boulderId: UUID, in gymId: UUID, to boulder: SectionBoulderInput) async throws {
        throw APIError.unauthorized
    }

    func setArchived(_ boulderId: UUID, in gymId: UUID, archived: Bool) async throws {
        throw APIError.unauthorized
    }

    func bringBackAll(with boulderId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        throw APIError.unauthorized
    }

    func say(_ choice: SectionStyleChoice, about boulderId: UUID, in gymId: UUID) async throws -> SectionStyleAnswer {
        throw APIError.unauthorized
    }

    func addSection(_ name: String, to gymId: UUID) async throws -> SectionName {
        throw APIError.unauthorized
    }

    func rename(_ sectionId: UUID, in gymId: UUID, to name: String) async throws {
        throw APIError.unauthorized
    }

    func setClosed(_ sectionId: UUID, in gymId: UUID, closed: Bool) async throws {
        throw APIError.unauthorized
    }

    func reset(_ sectionId: UUID, in gymId: UUID) async throws {
        throw APIError.unauthorized
    }

    func undoReset(_ reset: SectionLastReset, of sectionId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        throw APIError.unauthorized
    }
}
