import Foundation

/// The one read of a boulder's older state, for the boulder page's "Then" and the revise's "Hold to see original":
/// its holds at the generation the instance names, then the panels of that generation.
enum BoulderOriginalRead {
    static func read(
        wallId: UUID, boulderId: UUID, service: any GenerationReadService
    ) async -> BoulderOriginalAnswer {
        do {
            let then = try await service.then(wallId, boulderId: boulderId)
            // A cancelled read changes nothing, even when the request itself still answered.
            guard !Task.isCancelled else {
                return .cancelled
            }
            guard let generation = then.generation else {
                return .nothingOlder
            }
            let panels = try await service.panels(wallId, generation: generation).panels
            guard !Task.isCancelled else {
                return .cancelled
            }
            return BoulderOriginal(then: then, panels: panels).map(BoulderOriginalAnswer.original) ?? .unshowable
        } catch is CancellationError {
            return .cancelled
        } catch let error as URLError where error.code == .cancelled {
            return .cancelled
        } catch {
            return .failed
        }
    }
}
