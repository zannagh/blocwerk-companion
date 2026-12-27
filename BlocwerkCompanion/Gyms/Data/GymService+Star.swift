import Foundation

extension GymService {
    /// Sends the star, and notes an instance without stars so that none is offered again. The words of a refusal are the
    /// instance's own where it gave them.
    @MainActor
    func star(_ gymId: UUID, _ favourite: Bool) async -> GymStarOutcome {
        do {
            try await setFavourite(favourite, of: gymId)
            return .done
        } catch APIError.status(404) {
            GymRouteSupport.shared.noteMissing(.favourite, in: self)
            return .unsupported
        } catch APIError.rejected(let message) {
            return .failed(message)
        } catch {
            return .failed(ActivityError.message(for: error, doing: favourite ? "star the gym" : "take the star back"))
        }
    }
}
