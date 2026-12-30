import CoreGraphics
import Foundation

/// Finds the suggested pull directions their places, for a photo of the size it rests at.
@MainActor
final class HoldPullSuggestionPlaces {
    private struct Question: Equatable {
        let holds: [EditedHold]
        let chosen: UUID?
        let size: CGSize
    }

    /// With more holds than this it takes longer than a frame, so it is done beside the main thread.
    private static let large = 150

    private(set) var places: HoldPullSuggestionLayout?
    private var question: Question?
    private var work: Task<Void, Never>?

    /// `ready` is called when places came later than this returned.
    func place(_ state: HoldStageState, size: CGSize, ready: @escaping @MainActor () -> Void) {
        let suggested = state.suggested
        guard !suggested.isEmpty else {
            work?.cancel()
            (places, question) = (nil, nil)
            return
        }
        let next = Question(holds: state.holds, chosen: state.selectedId, size: size)
        guard next != question else {
            return
        }
        // On a photo of another size none stands where it belongs.
        places = question?.size == size ? places : nil
        question = next
        work?.cancel()
        let shown = Set(suggested.map(\.id))
        guard next.holds.count > Self.large else {
            places = HoldPullSuggestionLayout(next.holds, shown: shown, chosen: next.chosen, size: size)
            return
        }
        work = Task { [weak self] in
            let placed = await Task.detached(priority: .userInitiated) {
                HoldPullSuggestionLayout(next.holds, shown: shown, chosen: next.chosen, size: size)
            }.value
            if !Task.isCancelled {
                self?.places = placed
                ready()
            }
        }
    }
}
