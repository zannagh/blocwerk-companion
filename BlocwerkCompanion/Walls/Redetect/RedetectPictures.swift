import CoreGraphics
import Foundation

/// A card's two pictures, as the web's `RedetectCard` builds them: the wall as it is stored and as it would be, both the
/// same part of the panel photo.
struct RedetectPictures: Equatable, Sendable {
    /// Room around the outlines, as a factor on their extent.
    private static let room = 1.9
    /// The narrowest part shown, in photo widths.
    private static let narrowest = 0.03

    /// The part of the photo both show, 0..1 along each side; square on the photo, and past its edge for a hold at the edge.
    let frame: CGRect
    let now: [RedetectOutline]
    let then: [RedetectOutline]

    /// Nil when anything the card is about is missing: half a picture would mislead.
    static func of(_ proposal: RedetectProposal, in plan: RedetectPlan, holds: [UUID: PanelHold]) -> RedetectPictures? {
        let others = proposal.otherHoldIds.compactMap { holds[$0] }
        let seen = proposal.detections.compactMap { index in plan.detections?.first { $0.index == index } }
        let hold = proposal.holdId.flatMap { holds[$0] }
        guard let aspect = plan.photoAspect, aspect > 0,
              others.count == proposal.otherHoldIds.count, seen.count == proposal.detections.count,
              (hold == nil) == (proposal.kind == "NewHold")
        else {
            return nil
        }
        let focus = hold.map { [RedetectOutline($0, .focus)] } ?? []
        var now = focus
        var then: [RedetectOutline] = []
        switch proposal.kind {
        case "Merge":
            now += others.map { RedetectOutline($0, .going) }
            then = focus
        case "Stack":
            now += others.map { RedetectOutline($0, .focus) }
            then = others.map { RedetectOutline($0, .base) } + focus
        case "NotFound":
            break
        case "NewHold":
            now = others.map { RedetectOutline($0, .onIt) }
            then = seen.map { RedetectOutline($0, .base) } + now
        default:
            then = seen.map { RedetectOutline($0, .focus) }
        }
        // Every kind but "not found" leaves something on the wall.
        guard proposal.kind == "NotFound" || !then.isEmpty, proposal.kind != "NewHold" || !seen.isEmpty else {
            return nil
        }
        return RedetectPictures(frame: frame(around: now + then, aspect: aspect), now: now, then: then)
    }

    private static func frame(around outlines: [RedetectOutline], aspect: Double) -> CGRect {
        let box = outlines.map { $0.path(in: CGSize(width: 1, height: 1)).boundingRect }.reduce(CGRect.null) { $0.union($1) }
        // Heights are measured in photo widths, so the part is square on the photo.
        let side = max(narrowest, room * max(box.width, box.height / aspect))
        return CGRect(x: box.midX - side / 2, y: box.midY - side * aspect / 2, width: side, height: side * aspect)
    }
}
