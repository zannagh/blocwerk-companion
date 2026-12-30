import Foundation
import Observation

/// The open and closed sections of a gym, for the people who run it, and adding one after the other.
@MainActor
@Observable
final class GymManageSectionsModel {
    /// Nil until they were read.
    private(set) var open: [GymSection]?
    private(set) var error: String?
    /// The one added last on this page.
    private(set) var added: SectionName?
    let addition: SectionAddModel

    let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
        addition = SectionAddModel(gymId: gymId, service: service)
    }

    /// The instance takes changes from this reader; false also until it has said so.
    var isOffered: Bool { addition.closed != nil }

    /// A read that fails keeps what is shown.
    func load() async {
        async let closed: Void = addition.load()
        do {
            open = try await service.sections(of: gymId) ?? []
            error = nil
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the sections")
            }
        }
        await closed
    }

    func add() async {
        if let new = await addition.add() {
            added = new
            await load()
        }
    }
}
