import Foundation
import Observation

/// One "what others see of you" card: a picked answer is only marked, and nothing is sent before "Save".
@MainActor
@Observable
final class ShownAsModel {
    let place: ShownAsPlace
    private(set) var picked: ShownAs?
    private(set) var isSaved = false
    private(set) var isSaving = false
    /// The made-up name is no answer any more: the instance refused it, or the own name was shown while this card lived. The
    /// profile does not say beforehand whether it is still possible.
    private(set) var isMadeUpRefused = false

    init(place: ShownAsPlace) {
        self.place = place
    }

    func isRefused(_ answer: ShownAs, holding: ShownAs) -> Bool {
        answer == .madeUp && (holding == .name || isMadeUpRefused)
    }

    func pick(_ answer: ShownAs, through profile: ProfileViewModel) {
        picked = answer
        isSaved = false
        profile.clearError(place.field)
    }

    func cancel(through profile: ProfileViewModel) {
        picked = nil
        profile.clearError(place.field)
    }

    func save(through profile: ProfileViewModel) async {
        guard let answer = picked, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        let before = profile.profile.flatMap { place.answer(in: $0) }
        guard let failure = await profile.save(answer, in: place) else {
            picked = nil
            isSaved = true
            isMadeUpRefused = isMadeUpRefused || answer == .name || before == .name
            return
        }
        if answer == .madeUp, Self.isBadRequest(failure) {
            isMadeUpRefused = true
            picked = nil
        }
    }

    private static func isBadRequest(_ error: any Error) -> Bool {
        ProfileViewModel.refusal(error) != nil || error as? APIError == .status(400)
    }
}
