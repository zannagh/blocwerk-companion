import Foundation

/// What a failed write came to, judged by the findings read after it: the answer may have arrived although the reply
/// was lost, or somebody else may have answered meanwhile.
struct LookOverOutcome: Equatable {
    var isDone = false
    var failure: String?
    var notice: String?

    init(_ write: LookOverWrite, error: any Error, read: LookOverFindings) {
        // A refusal is the instance's word that it did not do it; without one it may have.
        let isLost = !APIError.isRefusal(error)
        failure = LookOverFailure.shown(for: error)
        switch write {
        case .answer(let before, let answer, let newHold, let target):
            let now = read.findings.first { $0.id == before.id }
            // "Different hold" does not close a finding: it stays open as the replaced case, asked next.
            if answer == .differentHold, let now, now.isOpen, now.details.converted, !before.details.converted {
                if isLost {
                    conclude()
                } else {
                    failure = "This was answered meanwhile: \(LookOverCardCopy.button(before, answer))."
                }
                return
            }
            judge(now, answer: answer, newHold: newHold, target: target, isLost: isLost)
        case .undo(let before):
            judge(read.findings.first { $0.id == before.id }, undoing: before, isLost: isLost)
        case .finish:
            if isLost, !read.state.pending {
                conclude()
            }
        case .group(let action):
            if isLost {
                let asked = Set(action.request.findingIds)
                let open = read.findings.count { asked.contains($0.id) && $0.isOpen }
                failure = nil
                notice = "\(asked.count - open) of \(asked.count) are answered now."
            }
        }
    }

    private mutating func judge(
        _ now: LookOverFinding?, answer: LookOverAnswerKind, newHold: [UUID]?, target: UUID?, isLost: Bool
    ) {
        guard let now, now.status == 1 || now.status == 3 else {
            return
        }
        // No boulder keeping the hold is recorded as its removal.
        let isRemoval = newHold?.isEmpty == true
        let isWanted = now.status == 1 && now.details.answer == (isRemoval ? .removeHold : answer)
            && now.details.newHoldBoulders == (isRemoval ? nil : newHold?.count)
            && (answer != .reassign || now.otherHoldId == target)
        if isLost && isWanted {
            conclude()
        } else {
            answeredMeanwhile(now)
        }
    }

    private mutating func judge(_ now: LookOverFinding?, undoing before: LookOverFinding, isLost: Bool) {
        guard let now else {
            return
        }
        if now.isOpen {
            if isLost {
                conclude()
            }
        } else if now.status != before.status || now.details.answer != before.details.answer
            || now.details.newHoldBoulders != before.details.newHoldBoulders {
            answeredMeanwhile(now)
        }
    }

    private mutating func answeredMeanwhile(_ now: LookOverFinding) {
        failure = "This was answered meanwhile: \(LookOverCardCopy.answered(now))."
    }

    private mutating func conclude() {
        isDone = true
        failure = nil
    }
}
