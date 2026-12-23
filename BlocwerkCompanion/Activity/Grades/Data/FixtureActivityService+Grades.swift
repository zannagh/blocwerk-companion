import Foundation

/// `-bwTabSamples session,grades` shows the grade pad; with `failing` nothing is saved.
extension FixtureActivityService {
    private var isFailing: Bool {
        DebugLaunch.tabSamples?.contains("failing") == true
    }

    func takesGradeClimbs() async throws -> Bool { true }

    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession {
        DebugLaunch.sampleSession(["grades"])
    }

    func logClimb(_ climb: GradeClimbRequest, gymId: UUID?) async throws -> GradeClimb {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
        return GradeClimb(id: UUID(), grade: GradeScale.toFont(climb.grade) ?? climb.grade, type: climb.type)
    }

    func deleteClimb(_ id: UUID, gymId: UUID?) async throws {}

    func saveGradeScale(usesFont: Bool) async throws {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
    }
}
