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
            (section, isMissing, error) = (found, found == nil, nil)
            filter.dropGone(from: found?.boulders ?? [])
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the boulders")
            }
        }
    }
}
