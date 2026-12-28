import Foundation

/// The grade discussion over the fixtures. Without a sample it is an instance that has none (404); with one, the sample
/// boulders have an open discussion that the reader may write in.
actor StubGradeDiscussionService: GradeDiscussionService {
    private static let disputed = [
        "3684eda9-3d87-4a3d-aaae-45959a323298", "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e",
        "6b1b0c2e-1111-4a6f-9c11-00000000f001",
    ]

    private let sample: String?
    private var boulders: [String: [GradeDiscussionMessage]] = [:]

    init(sample: String?) {
        self.sample = sample
    }

    func discussion(_ boulder: String, lap: Int?, includeClosed: Bool) async throws -> GradeDiscussionAnswer {
        try answer(boulder)
    }

    func post(_ boulder: String, _ request: GradeDiscussionPost) async throws -> GradeDiscussionAnswer {
        var messages = try messages(boulder)
        messages.append(
            GradeDiscussionMessage(
                id: UUID(), authorId: nil, authorName: "You", hasAvatar: false, isDecider: sample == "setter",
                text: request.text, createdAt: .now, canDelete: true))
        boulders[boulder] = messages
        return try answer(boulder)
    }

    func delete(_ boulder: String, messageId: UUID, lap: Int?) async throws -> GradeDiscussionAnswer {
        boulders[boulder] = try messages(boulder).filter { $0.id != messageId }
        return try answer(boulder)
    }

    private func answer(_ boulder: String) throws -> GradeDiscussionAnswer {
        let messages = try messages(boulder)
        return GradeDiscussionAnswer(
            discussion: GradeDiscussion(
                lap: 1, isOpen: true, setGrade: "6B", openedAt: .now.addingTimeInterval(-86_400), resolvedAt: nil,
                resolvedGrade: nil, messageCount: messages.count, canPost: true, messages: messages))
    }

    private func messages(_ boulder: String) throws -> [GradeDiscussionMessage] {
        guard sample != nil, Self.disputed.contains(String(boulder.suffix(36))) else {
            throw APIError.status(404)
        }
        if let known = boulders[boulder] {
            return known
        }
        let made = [
            Self.message("Mo", "The crux is a 6C move for me: the heel hook is not obvious.", ago: 7_200, decider: false),
            Self.message("Sam", "Agreed it is hard, but it is short. We will look at it on Saturday.", ago: 3_600, decider: true),
        ]
        boulders[boulder] = made
        return made
    }

    private static func message(_ name: String, _ text: String, ago: TimeInterval, decider: Bool) -> GradeDiscussionMessage {
        GradeDiscussionMessage(
            id: UUID(), authorId: UUID(), authorName: name, hasAvatar: false, isDecider: decider, text: text,
            createdAt: .now.addingTimeInterval(-ago), canDelete: false)
    }
}
