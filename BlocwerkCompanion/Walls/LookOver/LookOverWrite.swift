import Foundation

/// What a write of the look-over was meant to do, to tell from the findings read afterwards whether it happened.
enum LookOverWrite {
    case answer(LookOverFinding, LookOverAnswerKind, newHold: [UUID]?, target: UUID?)
    case undo(LookOverFinding)
    case finish
    case group(LookOverGroupAction)
}
