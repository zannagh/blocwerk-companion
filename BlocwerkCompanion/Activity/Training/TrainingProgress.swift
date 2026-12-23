import Foundation

/// Which session the sets on the screen belong to, and how often it changed.
struct TrainingProgress: Equatable, Sendable {
    /// Made here, once per session: every send of it carries this key, so none can save it twice.
    private(set) var key = UUID()
    /// Counts up with every change; 0 while there is no set.
    private(set) var revision = 0
    private(set) var firstSetAt: Date?
    private(set) var lastSetAt: Date?

    init() {}

    /// A draft of an older version has no revision and no times: it was never sent set by set.
    init(_ draft: some SessionDraft) {
        key = draft.clientRequestId
        revision = max(draft.revision ?? 1, 1)
        firstSetAt = draft.firstSetAt
        lastSetAt = draft.lastSetAt
    }

    mutating func setFinished(at time: Date) {
        revision += 1
        firstSetAt = firstSetAt ?? time
        lastSetAt = time
    }

    /// The edge or the weight changed; they hold for the whole session.
    mutating func loadChanged() {
        revision += 1
    }
}
