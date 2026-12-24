import Foundation
import Observation

/// Adds a section to a gym, and knows its closed ones. For the people who run the gym.
@MainActor
@Observable
final class SectionAddModel {
    /// Nil while the instance has not said that it takes changes from this reader.
    private(set) var closed: [SectionName]?
    var name = "" {
        didSet {
            if name.count > SectionManageModel.nameLimit {
                name = String(name.prefix(SectionManageModel.nameLimit))
            }
        }
    }
    private(set) var isBusy = false
    private(set) var error: String?

    private let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    var canAdd: Bool {
        !isBusy && !trimmedName.isEmpty
    }

    /// Only an extra of the gym's page: a read that fails keeps what is there and says nothing.
    func load() async {
        do {
            closed = try await service.closedSections(of: gymId)
        } catch APIError.status(403) {
            closed = nil
        } catch {}
    }

    /// The new section; nil when it was not added. The instance refuses a second one of the same name, so trying again is safe.
    func add() async -> SectionName? {
        guard canAdd else {
            return nil
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            let added = try await service.addSection(trimmedName, to: gymId)
            name = ""
            return added
        } catch {
            self.error = SectionChangeError.message(for: error, failed: "The section was not added")
            return nil
        }
    }

    func cancel() {
        (name, error) = ("", nil)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
