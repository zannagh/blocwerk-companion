import Foundation
import Observation

/// Renames, closes and resets a section.
@MainActor
@Observable
final class SectionManageModel {
    static let nameLimit = 64

    /// As typed; it stays while the page reads itself again.
    var name = "" {
        didSet {
            if name.count > Self.nameLimit {
                name = String(name.prefix(Self.nameLimit))
            }
        }
    }
    private(set) var isBusy = false
    private(set) var error: String?
    /// What happened, where the page alone does not show it.
    private(set) var said: String?

    @ObservationIgnored private var isOpened = false
    private let gymId: UUID
    private let sectionId: UUID
    private let service: any GymService

    init(gymId: UUID, sectionId: UUID, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.service = service
    }

    /// The name opens on the section's.
    func open(on section: SectionBoulders) {
        if !isOpened {
            (isOpened, name) = (true, section.name)
        }
    }

    func canRename(from old: String) -> Bool {
        !isBusy && !trimmedName.isEmpty && trimmedName != old
    }

    /// Each says whether it was done.
    func rename() async -> Bool {
        await run("The name was not saved") {
            try await service.rename(sectionId, in: gymId, to: trimmedName)
            return nil
        }
    }

    func setClosed(_ closed: Bool) async -> Bool {
        await run(closed ? "The section was not closed" : "The section was not opened") {
            try await service.setClosed(sectionId, in: gymId, closed: closed)
            return nil
        }
    }

    func reset() async -> Bool {
        await run("The section was not reset") {
            try await service.reset(sectionId, in: gymId)
            return nil
        }
    }

    func undo(_ reset: SectionLastReset) async -> Bool {
        await run("The reset was not undone") {
            try await service.undoReset(reset, of: sectionId, in: gymId).said
        }
    }

    static let closeQuestion = "Close this section? It leaves the gym's page, and nobody logs or writes in it any more. "
        + "You find it on the gym's page under closed sections and can open it again."

    static func resetQuestion(_ boulders: Int) -> String {
        "Is everything here off the wall? \(boulders == 1 ? "The boulder goes" : "All \(boulders) boulders go") to the archive, "
            + "with what people logged and wrote. If that was a mistake, you can undo it here for 7 days."
    }

    static func undoQuestion(_ boulders: Int) -> String {
        "Bring back \(boulders == 1 ? "the boulder" : "the \(boulders) boulders") that went with the last reset? "
            + "What was added since then stays."
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func run(_ failed: String, _ change: () async throws -> String?) async -> Bool {
        guard !isBusy else {
            return false
        }
        (isBusy, error, said) = (true, nil, nil)
        defer { isBusy = false }
        do {
            said = try await change()
            return true
        } catch {
            self.error = SectionChangeError.message(for: error, failed: failed)
            return false
        }
    }
}
