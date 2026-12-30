import Foundation
import Observation

/// Who is barred from a gym, in its settings and for its admins.
@MainActor
@Observable
final class GymBarsModel {
    private(set) var bars: [GymBar] = []
    /// The instance has no route for bars.
    private(set) var isUnsupported = false
    private(set) var readError: String?
    private(set) var error: String?
    private(set) var said: String?
    private(set) var isBusy = false

    private let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    static let takeDownLost = "No answer came from the instance, so what they added may or may not be taken down. The list "
        + "shows who is barred now; you can take it down once more."

    /// Nothing at all while nobody is barred.
    var shows: Bool {
        !bars.isEmpty || said != nil || error != nil || readError != nil
    }

    @discardableResult
    func load() async -> Bool {
        do {
            let found = try await service.bars(of: gymId)
            (bars, isUnsupported, readError) = (found ?? [], found == nil, nil)
            return true
        } catch {
            // No admin any more: the names are not theirs to see.
            if case APIError.status(let status) = error, status == 403 || status == 404 {
                bars = []
            }
            if !Task.isCancelled {
                readError = ActivityError.message(for: error, doing: "load who is barred")
            }
            return false
        }
    }

    /// Deletes what they wrote and takes down the boulders they added.
    func takeDown(_ bar: GymBar) async {
        await run(lost: Self.takeDownLost) {
            let count = try await service.takeDownAll(ofBar: bar.id, in: gymId)
            said = count > 0 ? "Taken down: \(count)." : "There was nothing left to take down."
        }
    }

    /// Lets them take part again.
    func lift(_ bar: GymBar) async {
        await run(lost: GymSettingsModel.readAgain) {
            try await service.lift(bar: bar.id, in: gymId)
            said = "They can take part again."
        }
    }

    private func run(lost: String, _ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error, said) = (true, nil, nil)
        defer { isBusy = false }
        do {
            try await change()
            await load()
        } catch {
            if APIError.isRefusal(error) {
                self.error = SectionChangeError.message(for: error, failed: "That didn't work")
                await load()
            } else {
                // The instance may have done it all the same: what stands is read, never guessed.
                self.error = await load() ? lost : GymSettingsModel.unknown
            }
        }
    }
}
