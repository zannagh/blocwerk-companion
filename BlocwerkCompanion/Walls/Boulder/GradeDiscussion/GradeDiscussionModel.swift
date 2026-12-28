import Foundation
import Observation

/// The grade discussion of the boulder page. A refused message shows the instance's reason and reads the discussion again.
@MainActor
@Observable
final class GradeDiscussionModel {
    /// The most a message may have (the instance's limit).
    static let limit = 1024

    /// The boulder's path on the instance.
    let boulder: String
    private(set) var discussion: GradeDiscussion?
    private(set) var refusal: String?
    private(set) var isBusy = false
    /// The closed round's messages are shown.
    private(set) var showsClosed = false
    var draft = ""
    /// Counts the saved changes: a read that began before one would bring the old messages back.
    private var changes = 0
    /// Kept across a failed send so that a retry is the same message.
    private var requestId = UUID()

    init(boulder: String) {
        self.boulder = boulder
    }

    /// The card shows with a discussion that is open, or a closed one to settle with a row.
    var isShown: Bool {
        discussion != nil
    }

    var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return discussion?.canPost == true && !text.isEmpty && text.utf16.count <= Self.limit && !isBusy
    }

    /// Reads the discussion of `lap` (nil: the instance picks); a read that fails keeps the last one.
    func load(_ service: (any GradeDiscussionService)?, lap: Int?) async {
        guard let service else {
            return
        }
        let before = changes
        do {
            let found = try await service.discussion(boulder, lap: lap, includeClosed: showsClosed).discussion
            if before == changes {
                discussion = found
            }
        } catch APIError.status(404) {
            discussion = nil
        } catch {}
    }

    /// Reads the discussion of the grade the votes are about: on a circuit the disputed lap, else the instance picks.
    func load(_ service: (any GradeDiscussionService)?, after votes: GradeVotesModel) async {
        let blocks = votes.blocks
        let lap = blocks.count == 1 ? blocks.first?.lap : blocks.first { $0.disputed }?.lap
        await load(service, lap: lap)
    }

    /// Shows or hides the messages of the closed round.
    func toggleClosed(_ service: (any GradeDiscussionService)?) async {
        showsClosed.toggle()
        await load(service, lap: discussion?.lap)
    }

    func send(_ service: (any GradeDiscussionService)?) async {
        guard canSend, let lap = discussion?.lap else {
            return
        }
        let post = GradeDiscussionPost(
            text: draft.trimmingCharacters(in: .whitespacesAndNewlines), lap: lap, clientRequestId: requestId)
        if await save(service, { try await $0.post(boulder, post) }) {
            draft = ""
            requestId = UUID()
        }
    }

    func delete(_ service: (any GradeDiscussionService)?, _ message: GradeDiscussionMessage) async {
        let lap = discussion?.lap
        await save(service) { try await $0.delete(boulder, messageId: message.id, lap: lap) }
    }

    @discardableResult
    private func save(
        _ service: (any GradeDiscussionService)?,
        _ write: (any GradeDiscussionService) async throws -> GradeDiscussionAnswer
    ) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        refusal = nil
        defer { isBusy = false }
        do {
            discussion = try await write(service).discussion
            changes += 1
            return true
        } catch {
            if case APIError.rejected(let message) = error {
                refusal = message
            } else if case APIError.status(409) = error {
                refusal = "This grade is no longer disputed."
            } else {
                refusal = "That could not be saved. Try again."
            }
            await load(service, lap: discussion?.lap)
            return false
        }
    }
}
