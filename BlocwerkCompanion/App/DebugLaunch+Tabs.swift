import Foundation

extension DebugLaunch {
    /// `-bwTabSamples home,session` shows the bottom bar's Home and Session items without an instance. More words:
    /// `project` (one is set), `old` (an instance without session projects), `closing` (about to time out), `ended` (the
    /// sheet after ending), `gym` or `grades` (the session is in a gym, or in no place), `failing`
    /// (no climb by grade is saved), `gyms` (the sample gyms, `FixtureGymService`),
    /// `logging` (a past session is open for logging; a start in a gym is refused for it).
    static var tabSamples: Set<String>? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwTabSamples").map { Set($0.split(separator: ",").map(String.init)) }
        #else
        nil
        #endif
    }

    /// The sample gyms let every account add one, unless `suggestonly` stands in for an instance that does not.
    static var samplesAddGyms: Bool {
        tabSamples.map { $0.contains("gyms") && !$0.contains("suggestonly") } ?? false
    }

    static func sampleSession(_ samples: Set<String>) -> ClimbingSession {
        let project = SessionProject(
            boulderId: UUID(uuidString: "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")!, wallId: sampleWallId, name: "Pinky To(e) Pinky", grade: "6B",
            lapGrades: ["6C", "7A"])
        if samples.contains("gym") || samples.contains("grades") {
            let isGym = samples.contains("gym")
            return ClimbingSession(
                id: isGym ? sampleGymSessionId : UUID(), wallId: nil, startedAt: .now.addingTimeInterval(-2_500), endedAt: nil, project: .empty,
                gymId: isGym ? FixtureGymService.gymId : nil, gymName: isGym ? "Boulder Gym" : nil)
        }
        return ClimbingSession(
            id: sampleSessionId, wallId: sampleWallId, startedAt: .now.addingTimeInterval(-2_500), endedAt: nil, wallName: "Wide",
            project: samples.contains("old") ? .unsupported : SessionProjectState(samples.contains("project") ? project : nil),
            closesAt: samples.contains("closing") ? .now.addingTimeInterval(600) : nil)
    }

    /// `-bwTabSamples logging`: a past session open in the sample gym, three days ago.
    static var sampleLogging: ClimbingSession {
        let moved = FixtureLoggingState.moved
        let start = moved?.start ?? Date.now.addingTimeInterval(-259_200)
        return ClimbingSession(
            id: sampleLoggingId, wallId: nil, startedAt: start, endedAt: start.addingTimeInterval(Double(moved?.minutes ?? 90) * 60),
            gymId: FixtureGymService.gymId, gymName: "Boulder Gym", loggingOpenedAt: .now,
            activityId: ActivityFixtures.id(0))
    }

    static var sampleFinish: SessionFinish {
        FixtureActivityService.finish(of: sampleSession([]))
    }

    /// Fixed: the sheets compare the session they showed with the one that is open.
    private static let sampleSessionId = UUID()
    private static let sampleLoggingId = UUID()
    private static let sampleGymSessionId = UUID()
    static let sampleWallId = UUID(uuidString: "5c97d764-de30-4729-876a-057113711c6a")!
}
