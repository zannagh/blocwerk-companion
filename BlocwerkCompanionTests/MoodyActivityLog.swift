import Foundation
@testable import Blocwerk

/// An empty log that cannot be read, answers from the phone's store, or answers itself.
actor MoodyActivityLog: ActivityLogService {
    enum Mood {
        case broken
        case saved
        case fresh
    }

    private var mood = Mood.broken

    func set(_ mood: Mood) {
        self.mood = mood
    }

    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        if mood == .broken {
            throw URLError(.badServerResponse)
        }
        return ActivityLogPage(items: [], totalCount: 0, page: page, pageSize: pageSize, isSaved: mood == .saved)
    }

    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        try await wall(wallId, page: page, pageSize: pageSize)
    }
}
