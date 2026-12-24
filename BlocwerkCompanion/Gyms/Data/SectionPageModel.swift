import Foundation
import Observation

/// One section of a gym: the boulders there now, or those that stood there before.
@MainActor
@Observable
final class SectionPageModel {
    var filter = SectionFilter()
    private(set) var section: SectionBoulders?
    private(set) var isMissing = false
    private(set) var error: String?
    /// The instance has the boulder's own page, so a row leads there.
    private(set) var opensBoulders = false

    /// The instances that answered for a boulder, so they are not asked again.
    private static var answering: Set<String> = []

    private let gymId: UUID
    private let sectionId: UUID
    private let isArchive: Bool
    private let service: any GymService

    init(gymId: UUID, sectionId: UUID, isArchive: Bool, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.isArchive = isArchive
        self.service = service
    }

    func load() async {
        do {
            let found = try await service.boulders(of: sectionId, in: gymId, archived: isArchive)
            let opens = await answersForBoulders(found)
            guard !Task.isCancelled else {
                return
            }
            (section, opensBoulders, isMissing, error) = (found, opens, found == nil, nil)
            filter.dropGone(from: found?.boulders ?? [])
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the boulders")
            }
        }
    }

    /// Asked with the first boulder of the list. An instance without the route says "not there"; anything else, an
    /// error too, leaves it to the boulder's page to say what is wrong.
    private func answersForBoulders(_ found: SectionBoulders?) async -> Bool {
        if Self.answering.contains(service.cacheIdentity) {
            return true
        }
        guard let first = found?.boulders.first else {
            return false
        }
        do {
            guard try await service.boulder(first.id, in: gymId) != nil else {
                return false
            }
        } catch {
            return true
        }
        Self.answering.insert(service.cacheIdentity)
        return true
    }
}
