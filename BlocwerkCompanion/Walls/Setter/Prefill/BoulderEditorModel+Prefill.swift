import Foundation

/// The revise's reads beyond the documents: the web's lineage pre-selection (with its guesses and notes, opening on
/// its panel) and the boulder's current setters, ticked as the web ticks them.
extension BoulderEditorModel {
    /// Takes the pre-selection in place of the documents' own; leaves the documents' when the read fails.
    func applyPrefill(from service: (any SetterReadService)?) async {
        guard case .revise(let boulderId) = mode, let service, unmappedCount == nil,
              let prefill = try? await service.prefill(wallId, boulderId: boulderId)
        else {
            return
        }
        apply(prefill)
    }

    func apply(_ prefill: RevisePrefill) {
        setPicks(Dictionary(prefill.holds.map { ($0.holdId, $0.role) }, uniquingKeysWith: { first, _ in first }))
        guessed = Set(prefill.holds.filter(\.guessed).map(\.holdId))
        guessedAtLoad = guessed.count
        splitCount = prefill.splitCount
        unmappedCount = prefill.unmappedCount
        let opening = prefill.startPanelId.flatMap { id in grid?.panels.first { $0.id == id } }
            ?? grid?.start(for: Set(picks.keys))
        if let opening {
            show(opening)
        }
    }

    /// Ticks the boulder's setters on a revise; untouched ticks are still not sent, so the setters stay as they are.
    func preTickSetters(from service: (any SetterReadService)?) async {
        guard case .revise(let boulderId) = mode, !settersTouched, let service,
              let entry = try? await service.meta(wallId).first(where: { $0.boulderId == boulderId })
        else {
            return
        }
        selectedSetters = Set(entry.setterIds)
    }
}
