import Foundation
import Observation

/// The report sheet: pick a reason, add a note, send; once sent the item is hidden for the reader and the sheet offers
/// to block whom it is by.
@MainActor
@Observable
final class ReportModel {
    enum Step: Equatable {
        case compose
        case sent
        /// The person was blocked from the sent step.
        case blocked
    }

    let target: ReportTarget
    var reason: ReportReason?
    var note = ""
    private(set) var step = Step.compose
    private(set) var isWorking = false
    private(set) var message: String?
    /// Called once the instance has the report, for a list that drops the item itself.
    @ObservationIgnored private let onSent: (() -> Void)?

    init(target: ReportTarget, onSent: (() -> Void)? = nil) {
        self.target = target
        self.onSent = onSent
    }

    var canSend: Bool {
        reason != nil && !isWorking
    }

    /// Sends the report. A comment, clip or photo is hidden at once; a boulder belongs to the wall and a person stays
    /// visible until blocked, so neither is hidden.
    func send(with service: (any ModerationService)?, store: ModerationStore) async {
        guard let reason, let service, !isWorking else {
            return
        }
        isWorking = true
        message = nil
        defer { isWorking = false }
        let reporter = store.scope
        do {
            try await service.report(target, reason: reason, note: note)
            if target.kind.hidesWhenReported {
                store.noteReported(target.targetId, in: reporter)
            }
            step = .sent
            onSent?()
        } catch {
            message = ModerationServices.message(for: error, doing: "send the report")
        }
    }

    /// "Also block": blocks whom the reported item is by.
    func blockAuthor(with service: (any ModerationService)?, store: ModerationStore) async {
        guard let author = target.author, let service, !isWorking else {
            return
        }
        isWorking = true
        message = nil
        defer { isWorking = false }
        do {
            try await store.block(author, with: service)
            step = .blocked
        } catch {
            message = ModerationServices.message(for: error, doing: "block \(author.name)")
        }
    }
}
