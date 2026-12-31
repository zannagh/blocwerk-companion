import CoreGraphics
import Foundation

/// What one step of undo or redo is about, told from the edit itself: its words, those of the web, and where it was.
struct HoldEditorStep: Equatable {
    let words: String
    /// Where the hold it is about was before the edit and after it, on the photo; nil where it was not there.
    let placeBefore: CGPoint?
    let placeAfter: CGPoint?

    /// The panel before the edit and after it, for undo and redo alike.
    init(before: HoldEditorSnapshot, after: HoldEditorSnapshot) {
        let old = Dictionary(before.holds.map { ($0.id, $0) }) { first, _ in first }
        let new = Dictionary(after.holds.map { ($0.id, $0) }) { first, _ in first }
        // A removal also changes what sat on the hold: it is told as the removal.
        if let removed = before.holds.first(where: { new[$0.id] == nil }) {
            self.init("removing \(Self.name(removed))", removed, nil)
            return
        }
        if let added = after.holds.first(where: { old[$0.id] == nil }) {
            self.init("adding \(Self.name(added))", nil, added)
            return
        }
        let changes = after.holds.compactMap { now in old[now.id].flatMap { $0 == now ? nil : (was: $0, now: now) } }
        let moved = changes.filter { $0.was.x != $0.now.x || $0.was.y != $0.now.y }
        let marks = Set(before.marked).symmetricDifference(after.marked)
            .union(Set(before.unmarked).symmetricDifference(after.unmarked))
        if !moved.isEmpty {
            // Of a pile the lowest one that moved is the one the finger took.
            let ids = Set(moved.map(\.now.id))
            let lead = moved.first { change in change.now.base.holdId.map { !ids.contains($0) } ?? true } ?? moved[0]
            self.init("moving \(moved.count > 1 ? "\(moved.count) holds" : Self.name(lead.was))", lead.was, lead.now)
        } else if marks.count == 1, let id = marks.first {
            // Before the hold's fields: a mark also takes its directions and product off.
            let isTakenBack = !after.marked.contains(id) && !before.unmarked.contains(id)
            self.init(isTakenBack ? "taking back a mark" : "marking a hold as changed", old[id], new[id])
        } else if let change = changes.first {
            let words = changes.count > 1 ? "an edit" : Self.changing(change.was, change.now)
            self.init(words, change.was, change.now)
        } else {
            self.init("an edit", nil, nil)
        }
    }

    private init(_ words: String, _ was: EditedHold?, _ now: EditedHold?) {
        self.words = words
        placeBefore = was.map { CGPoint(x: $0.x, y: $0.y) }
        placeAfter = now.map { CGPoint(x: $0.x, y: $0.y) }
    }

    private static func name(_ hold: EditedHold) -> String {
        hold.name ?? "a hold"
    }

    /// A hold's other fields, by the name it had before.
    private static func changing(_ was: EditedHold, _ now: EditedHold) -> String {
        let fields = [
            ("name", was.name != now.name), ("material", was.material != now.material), ("colour", was.color != now.color),
            ("type", was.category != now.category), ("kickboard", was.isOnKickboard != now.isOnKickboard),
            ("grip type", was.handType != now.handType), ("pull direction", was.pull != now.pull),
            ("suggested direction", was.pull == now.pull && was.proposedPull != now.proposedPull),
            ("squeeze", was.squeeze != now.squeeze), ("product", was.productId != now.productId),
            ("set hold", was.productId == now.productId && was.setMemberId != now.setMemberId),
            ("mounting", was.productId == now.productId && was.mount != now.mount),
            ("size", was.radius != now.radius), ("base", was.base != now.base),
        ].filter(\.1).map(\.0)
        let what = switch fields.count {
        case 0: unlisted(was, now)
        case 1: fields[0]
        case 2: "\(fields[0]) and \(fields[1])"
        default: "details"
        }
        return "changing the \(what)" + (was.name.map { " of \($0)" } ?? "")
    }

    /// The word for a change that none of the listed fields shows.
    private static func unlisted(_ was: EditedHold, _ now: EditedHold) -> String {
        var same = was
        same.outline = now.outline
        if same == now {
            return "outline"
        }
        same = was
        same.colorStillProposed = now.colorStillProposed
        return same == now ? "suggested colour" : "details"
    }
}
