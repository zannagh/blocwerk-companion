import Foundation

/// The tapped hold of the wall view with what is drawn and said about it.
struct HoldTapPick: Equatable {
    let hold: HoldsDocumentHold
    /// The hold it sits on.
    let base: HoldsDocumentHold?
    /// What overlaps it and what sits on it.
    let over: [HoldsDocumentHold]
    let words: String

    /// `counts` has no entry for a hold no boulder uses; nil when the counts are not known.
    init(_ hold: HoldsDocumentHold, of tap: HoldTap, counts: [UUID: Int]?) {
        let below = tap.below(hold), above = tap.above(hold), overlapping = tap.overlapping(hold)
        self.hold = hold
        base = below.first
        over = overlapping + above
        words = Self.words(
            color: hold.color, boulders: counts.map { $0[hold.id] ?? 0 }, base: below.first, above: above.count,
            overlapping: overlapping.count)
    }

    /// The same hold after the wall was read again; nil when it is gone.
    func again(in holds: [HoldsDocumentHold], counts: [UUID: Int]?) -> HoldTapPick? {
        let tap = HoldTap(holds)
        return tap.holds.first { $0.id == hold.id }.map { HoldTapPick($0, of: tap, counts: counts) }
    }

    /// The web's label: "Yellow · used by 3 boulders · on the blue hold · 2 holds on it · 1 overlapping". Without the
    /// number when it is not known; that can leave nothing to say.
    static func words(color: String?, boulders: Int?, base: HoldsDocumentHold?, above: Int, overlapping: Int) -> String {
        var parts: [String] = []
        if let name = name(color) {
            parts.append(name)
        }
        if let boulders {
            parts.append(boulders == 0 ? "not used by a boulder" : "used by \(boulders) \(boulders == 1 ? "boulder" : "boulders")")
        }
        if let base {
            parts.append(name(base.color).map { "on the \($0.lowercased()) hold" } ?? "on another hold")
        }
        if above > 0 {
            parts.append("\(above) \(above == 1 ? "hold" : "holds") on it")
        }
        if overlapping > 0 {
            parts.append("\(overlapping) overlapping")
        }
        return parts.joined(separator: " · ")
    }

    /// The hold's colour; the accent for a hold without one.
    static func hex(_ color: String?) -> UInt32 {
        if HoldPalette.color(color) == HoldPalette.unknown, let color, color.count == 7, color.hasPrefix("#"),
           let own = UInt32(color.dropFirst(), radix: 16) {
            return own
        }
        return HoldPalette.color(color).hex
    }

    private static func name(_ color: String?) -> String? {
        let known = HoldPalette.color(color)
        return known == HoldPalette.unknown ? nil : known.displayName
    }
}
