import Foundation
import Observation

/// The boulder page's "Now" and "Then": the boulder's older state, read when the boulder needs a look, and which of
/// the two is up.
@MainActor
@Observable
final class BoulderGenerationModel {
    private(set) var original: BoulderOriginal?
    var showsThen = false
    /// The boulder whose opening view was decided, so a reload does not flip the switch under the reader.
    private var openedFor: UUID?

    /// Reads the older state when `wanted`; without it (or without an answer for a boulder not read before) there is
    /// no switch. `drawnNow` is how many panels of today's wall carry the boulder's holds.
    func load(
        wallId: UUID, boulderId: UUID, wanted: Bool, drawnNow: Int, service: (any GenerationReadService)?
    ) async {
        guard wanted, let service else {
            clear()
            return
        }
        do {
            let then = try await service.then(wallId, boulderId: boulderId)
            // A read that was cancelled (the boulder no longer needs a look, or the wall moved on) changes nothing:
            // the read that replaced it decides.
            guard !Task.isCancelled else {
                return
            }
            guard let generation = then.generation else {
                clear()
                return
            }
            let panels = try await service.panels(wallId, generation: generation).panels
            guard !Task.isCancelled else {
                return
            }
            show(BoulderOriginal(then: then, panels: panels), boulderId: boulderId, drawnNow: drawnNow)
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            // Offline, or an instance without the routes: what was read for this boulder stays.
            if openedFor != boulderId {
                clear()
            }
        }
    }

    private func show(_ found: BoulderOriginal?, boulderId: UUID, drawnNow: Int) {
        original = found
        if found == nil {
            showsThen = false
        } else if openedFor != boulderId {
            showsThen = GenerationToggleRules.opensOnThen(hasThen: true, drawnNow: drawnNow)
        }
        openedFor = boulderId
    }

    private func clear() {
        original = nil
        showsThen = false
        openedFor = nil
    }
}
