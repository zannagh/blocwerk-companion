import Foundation
import Observation

/// One boulder of a gym's section and its comments.
@MainActor
@Observable
final class SectionBoulderModel {
    private(set) var detail: SectionBoulderDetail?
    /// Nil when the instance gave none.
    private(set) var comments: [CommentsDocumentComment]?
    private(set) var isMissing = false
    private(set) var error: String?

    let gymId: UUID
    let boulderId: UUID
    private let service: any GymService
    /// The newest read; an older one that ends later changes nothing.
    private var turn = 0

    init(gymId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.service = service
    }

    /// Reads both at once. True when both were read, so what the queue applied before is in them. After a good read an
    /// error keeps what is shown.
    @discardableResult
    func load() async -> Bool {
        turn += 1
        let asked = turn
        async let said = readComments()
        do {
            let found = try await service.boulder(boulderId, in: gymId)
            let answer = await said
            guard asked == turn, !Task.isCancelled else {
                return false
            }
            (detail, isMissing, error) = (found, found == nil, nil)
            comments = try answer.get()
            return found != nil
        } catch {
            if asked == turn, !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the boulder")
            }
            return false
        }
    }

    private func readComments() async -> Result<[CommentsDocumentComment]?, any Error> {
        do {
            return .success(try await service.comments(on: boulderId, in: gymId))
        } catch {
            return .failure(error)
        }
    }
}
