import Foundation
import Observation

/// Marking a boulder of a section as gone, and bringing it back.
@MainActor
@Observable
final class SectionBoulderActionsModel {
    private(set) var isBusy = false
    private(set) var error: String?
    /// What happened, where the page alone does not show it.
    private(set) var said: String?

    private let gymId: UUID
    private let boulderId: UUID
    private let service: any GymService

    init(gymId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.service = service
    }

    /// Each says whether it was done.
    func archive() async -> Bool {
        await run("The boulder was not marked as gone") {
            try await service.setArchived(boulderId, in: gymId, archived: true)
            return nil
        }
    }

    func bringBack() async -> Bool {
        await run("The boulder was not brought back") {
            try await service.setArchived(boulderId, in: gymId, archived: false)
            return nil
        }
    }

    func bringBackAll() async -> Bool {
        await run("The boulders were not brought back") {
            try await service.bringBackAll(with: boulderId, in: gymId).said
        }
    }

    static func archiveQuestion(isTeam: Bool) -> String {
        "Is this boulder off the wall? It goes to the archive, with everything people logged and wrote."
            + (isTeam ? "" : " Only the gym's team can bring it back.")
    }

    static func bringBackAllQuestion(_ boulders: Int) -> String {
        "One climber marked this boulder and \(boulders == 2 ? "1 other" : "\(boulders - 1) others") in this gym as gone, "
            + "from 7 days before this one until now. Bring all \(boulders) back? "
            + "Some of them may really be gone: you would have to mark those as gone again."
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
