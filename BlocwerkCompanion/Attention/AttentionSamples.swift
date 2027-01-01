import Foundation

/// Invented entries, one of each way an entry can look.
enum AttentionSamples {
    static let wall = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!

    static var entries: [AttentionEntry] {
        let ago = { (hours: Double) in Date.now.addingTimeInterval(-hours * 3_600) }
        return [
            AttentionEntry(
                kind: "Report", group: "Reports", entryId: UUID(), title: "Comment reported: spam",
                detail: "Wall: Garage", time: ago(2), path: "/walls/garage?view=settings", wallId: wall),
            AttentionEntry(
                kind: "AccessRequest", group: "PeopleAsking", entryId: UUID(), title: "Robin wants to join Garage",
                text: "We met at the gym on Tuesday.", detail: "account 2 months old", time: ago(5),
                path: "/walls/garage?view=settings", wallId: wall,
                answers: ["Approve", "ApproveAsGuest", "Decline", "DeclineAndBlock"], email: "robin@example.com",
                emailConfirmed: false),
            AttentionEntry(
                kind: "GymSuggestion", group: "PeopleAsking", entryId: UUID(), title: "Boulder Barn",
                detail: "Suggested by Kim · climbs there", time: ago(30), path: "/administration/gym-requests",
                answers: ["Approve", "Decline"], website: "https://example.com"),
            AttentionEntry(
                kind: "DisputedGrade", group: "WallsAndBoulders", entryId: UUID(), title: "Left arete: 6A or 6A+?",
                detail: "Your boulder on Garage · 2 votes say 6A+", time: ago(50), path: "/walls/garage", wallId: wall,
                grade: AttentionGrade(lap: 1, setGrade: "6A", moveTo: "6A+"), answers: ["MoveGrade", "KeepGrade"]),
            AttentionEntry(
                kind: "HoldProduct", group: "Approvals", entryId: UUID(), title: "Example Holds · Big jug",
                detail: "New product · by Kim", time: ago(70), path: "/administration/hold-products"),
            AttentionEntry(
                kind: "NewGym", group: "NewGyms", entryId: UUID(), title: "North Hall", time: ago(90),
                path: "/gyms/north-hall", answers: ["LooksFine", "Hide"]),
        ]
    }
}
