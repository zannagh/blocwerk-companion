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
    /// Until when it stands, where its section has a date.
    private(set) var upUntil: CalendarDay?

    let gymId: UUID
    let boulderId: UUID
    private let service: any GymService

    /// In its section, and neither archived nor taken down; nil until it was read.
    var isThere: Bool? {
        isMissing ? false : detail.map { !$0.isArchived && !$0.isTakenDown }
    }

    /// The newest read; an older one that ends later changes nothing.
    private var turn = 0

    init(gymId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.service = service
    }

    /// Reads both at once and says what was read. After a good read an error keeps what is shown.
    @discardableResult
    func load() async -> SectionBoulderRead {
        turn += 1
        let asked = turn
        async let said = readComments()
        do {
            let found = try await service.boulder(boulderId, in: gymId)
            let answer = await said
            guard asked == turn, !Task.isCancelled else {
                return .nothing
            }
            (detail, isMissing, error) = (found, found == nil, nil)
            SectionTagSupport.note([found?.tags], from: service.cacheIdentity)
            guard found != nil else {
                return .nothing
            }
            switch answer {
            case .success(let read):
                comments = read
                return .all
            case .failure(let failure):
                error = ActivityError.message(for: failure, doing: "load the boulder")
                return .boulderOnly
            }
        } catch {
            if asked == turn, !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the boulder")
            }
            return .nothing
        }
    }

    /// Read after the boulder, which does not wait for it. Not for one that is gone already, nor in a closed section.
    /// An error keeps what is shown.
    func readUntil() async {
        guard let found = detail, !found.isArchived, !found.isSectionClosed else {
            upUntil = nil
            return
        }
        do {
            let plan = try await service.settingPlan(of: gymId)
            if !Task.isCancelled {
                upUntil = plan?.section(found.sectionId)?.day
            }
        } catch {}
    }

    /// The answer to a vote. A read begun before it must not put the old one back.
    func take(_ answer: SectionStyleAnswer) {
        turn += 1
        detail?.myStyles = answer.mine
        if let tags = answer.tags {
            detail?.tags = tags
        }
    }

    /// The answer to hiding or showing a tag, in the same way.
    func take(_ answer: SectionHiddenAnswer) {
        turn += 1
        if let hidden = answer.hidden {
            detail?.hiddenStyles = hidden
        }
        if let tags = answer.tags {
            detail?.tags = tags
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
