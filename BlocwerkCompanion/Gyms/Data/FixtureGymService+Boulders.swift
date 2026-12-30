import Foundation

/// The sample boulders' own pages: "Yellow" has logs, stars and comments; "Black" takes nothing from anybody;
/// "Project" is archived; "Red" is not there.
extension FixtureGymService {
    private static let me = UUID(uuidString: "00000000-0000-0000-0000-00000000B10C")!

    func boulder(_ id: UUID, in gymId: UUID) async throws -> SectionBoulderDetail? {
        guard let boulder = (Self.now + Self.mapStanding).first(where: { $0.id == id }), boulder.name != "Red" else {
            return nil
        }
        let isYellow = boulder.name == "Yellow"
        let role = DebugLaunch.sectionRole
        return SectionBoulderDetail(
            id: id, gymId: gymId, gymName: "Boulder Gym", sectionId: Self.slab, sectionName: "Slab left of the entrance",
            isSectionClosed: false, name: boulder.name, grade: boulder.grade, holdColor: boulder.holdColor,
            setOn: boulder.setOn, rule: boulder.rule, isArchived: boulder.name == "Project", isTakenDown: false,
            addedBy: isYellow ? "Kim Setter" : nil, addedByMe: false, mayTakePart: boulder.name != "Black",
            mayModerate: DebugLaunch.tabSamples?.contains("gymadmin") == true, shownAs: .named,
            rating: SectionBoulderRating(average: isYellow ? DebugLaunch.averageSample : nil, count: isYellow ? 5 : 0, mine: isYellow ? 4 : nil),
            logs: isYellow ? Self.logs : [], mayEdit: role.map { $0 == "team" || isYellow },
            mayGrade: role.map { $0 == "team" }, mayArchive: role.map { _ in boulder.name != "Project" },
            mayBringBack: role.map { $0 == "team" && boulder.name == "Project" },
            goneBySamePerson: role.map { $0 == "team" && boulder.name == "Project" ? 3 : 0 },
            tags: Self.sampleTags(id), myStyles: Self.myStyles(id),
            maySayStyles: DebugLaunch.showsStyles ? boulder.name != "Black" : nil, hiddenStyles: Self.hiddenStyles(id))
    }

    func comments(on boulderId: UUID, in gymId: UUID) async throws -> [CommentsDocumentComment]? {
        guard boulderId == Self.now[0].id else {
            return []
        }
        let other = FeedActor(id: nil, name: "Quiet Otter", hasAvatar: false, avatarSha: nil)
        let own = FeedActor(id: Self.me, name: "Alex Climber", hasAvatar: false, avatarSha: nil)
        return [
            CommentsDocumentComment(
                id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d001")!, boulderId: boulderId, author: other,
                text: "The last move is easier with the left foot high.", createdAt: .now.addingTimeInterval(-3_600)),
            CommentsDocumentComment(
                id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d002")!, boulderId: boulderId, author: own,
                text: "Great warm-up.", createdAt: .now.addingTimeInterval(-90_000)),
        ]
    }

    private static var logs: [SectionBoulderLog] {
        [
            SectionBoulderLog(
                id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a101")!, type: .send,
                timestamp: .now.addingTimeInterval(-90_000), timeIsWallClock: false, laps: nil),
            SectionBoulderLog(
                id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a102")!, type: .attempt,
                timestamp: .now.addingTimeInterval(-260_000), timeIsWallClock: false, laps: nil),
        ]
    }
}
