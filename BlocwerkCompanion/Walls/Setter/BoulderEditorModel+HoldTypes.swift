import Foundation

/// The revise form's hold types: the grip the picked holds suggest, outlined while none is set (as on the web).
extension BoulderEditorModel {
    var inferredHoldType: Int {
        let byId = Dictionary((data?.holds?.holds ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let gripped = picks.compactMap { holdId, role -> Int? in
            guard let hold = byId[holdId], hold.category == "Hand", role.usage != .footOnly else {
                return nil
            }
            return BoulderHoldTypeFlags.grip(ofHand: hold.handType)
        }
        return BoulderFacetIndex.inferred(gripped)
    }
}
