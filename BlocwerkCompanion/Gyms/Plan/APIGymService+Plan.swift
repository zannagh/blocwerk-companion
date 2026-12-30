import Foundation

extension APIGymService {
    func settingPlan(of gymId: UUID) async throws -> GymSettingPlan? {
        try await client.getOptional(GymPaths.settingPlan(gymId))
    }

    func setResetDates(_ dates: ResetDates, in gymId: UUID) async throws -> [UUID] {
        let answer: Answer = try await client.worded("PUT", GymPaths.settingPlan(gymId), body: dates)
        return answer.needsNewDay
    }

    func clearResetDates(of sectionIds: [UUID], in gymId: UUID) async throws {
        try await client.wordedAction("POST", GymPaths.settingPlan(gymId) + "/clear", body: ["sectionIds": sectionIds])
    }

    func setUsualFinish(_ time: ClockTime?, in gymId: UUID) async throws {
        try await client.wordedAction("PUT", GymPaths.settingPlan(gymId) + "/usual-finish", body: ["finishBy": time])
    }

    private struct Answer: Decodable {
        let needsNewDay: [UUID]
    }
}

extension GymPaths {
    static func settingPlan(_ id: UUID) -> String {
        "\(gym(id))/setting-plan"
    }
}
