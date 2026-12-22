import Foundation

/// Something unsent the app cannot tell the owner of: what it is called, and when it was made (nil: not known).
struct UnclearItem: Equatable {
    let kind: MarkKindWords
    let madeAt: Date?

    init(_ mark: QueuedMark) {
        kind = MarkKindWords(mark.action)
        madeAt = mark.createdAt
    }

    init(_ job: UploadJob) {
        kind = MarkKindWords(job.target)
        madeAt = job.createdAt
    }

    init(_ draft: StoredTrainingDraft) {
        kind = MarkKindWords(draft.kind)
        madeAt = draft.savedAt
    }
}
