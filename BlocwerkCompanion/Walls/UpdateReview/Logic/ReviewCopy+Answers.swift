import Foundation

/// The answers' buttons and "answer all" (`ReviewCopy.Answer`, `AcceptAll` and `AcceptAllQuestion` on the web).
extension ReviewCopy {
    /// The button of an answer on an item.
    static func answer(_ item: ReviewItem, _ answer: ReviewAnswer) -> String {
        if let special = groupAnswer(item, answer) {
            return special
        }
        switch answer {
        case .stillThere: return "Still there"
        case .gone: return gone(item)
        case .keepNew: return "It is a hold"
        case .notAHold, .leaveOut: return "Not a hold"
        case .addAsHold: return "Add as a hold"
        case .sameHold: return "Same hold, not moved"
        case .moved: return "It moved here"
        case .dismiss: return "Not related"
        case .undo: return "Undo"
        case .keep: return "Keep"
        case .remove: return "Remove"
        case .notSame: return "Not the same hold"
        case .other(let name): return name
        }
    }

    /// "All N: …" for a group.
    static func acceptAll(_ group: ReviewGroup, _ count: Int) -> String {
        switch group {
        case .notFound: "All \(count): still there"
        case .leftOut, .conflicting3D: "All \(count): not a hold"
        case .newHold: "All \(count): it is a hold"
        case .moved: "All \(count): nothing moved"
        default: "All \(count): as proposed"
        }
    }

    /// What answering a whole group does, asked first.
    static func acceptAllQuestion(_ group: ReviewGroup, _ count: Int) -> String {
        switch group {
        case .notFound:
            "Mark \(plural(count, "hold")) as still on the wall without looking at each? They stay where they were and are not asked about after Apply."
        case .leftOut:
            "Leave \(plural(count, "detection")) out for good? None of them is offered again after Apply."
        case .newHold:
            "Keep \(plural(count, "detection")) as new holds? They go live with Apply."
        case .moved:
            "Answer \(plural(count, "item")) as \"nothing moved\"? The holds stay where they were and no boulder is marked."
        default:
            "Answer \(plural(count, "item")) as the update proposes?"
        }
    }

    /// The wording that depends on the group (a card's keep and remove mean different things per question).
    private static func groupAnswer(_ item: ReviewItem, _ answer: ReviewAnswer) -> String? {
        switch (item.group, answer) {
        case (.unsure, .keep): "Same hold"
        case (.unsure, .notSame): "Not the same hold"
        case (.handPlaced, .keep): item.answers.count == 1 ? "Understood" : "Merge is right"
        case (.handPlaced, .remove): "Don't merge"
        case (.replaced, .keep), (.possiblyRemoved, .keep): "Old hold still there"
        case (.replaced, .remove), (.possiblyRemoved, .remove): gone(item)
        case (.replaced, .sameHold): "Same hold (chalk or colour changed)"
        case (.conflicting3D, .keep): "Add as a hold"
        case (.conflicting3D, .remove): "Not a hold"
        default: nil
        }
    }

    private static func gone(_ item: ReviewItem) -> String {
        switch item.boulders.count {
        case 0: "Gone"
        case 1: "Gone (1 boulder goes to the archive)"
        case let n: "Gone (\(n) boulders go to the archive)"
        }
    }
}
