import Foundation

/// A session on this iPhone that is not saved, or not finished yet, and the person who logged it.
struct StoredTrainingDraft: Codable, Equatable, Identifiable, OwnedByReader, Sendable {
    /// The session's `clientRequestId`.
    let id: UUID
    let kind: TrainingKind
    /// The `HangboardDraft` or `PullupDraft`, encoded.
    let payload: Data
    /// Nil for one an older version left.
    var savedAt: Date?
    var ownerId: UUID?
    var ownerTag: String?
    /// The draft's own.
    var revision: Int?
    /// The session on the instance, once an earlier state of it was saved there.
    var savedId: UUID?
    /// True for a session that was discarded and that the instance has not been told about yet; `payload` is empty.
    var thrownAway: Bool?
    /// True once the instance has all of it. It stays until Finish, so that the screen can go on with it.
    var sent: Bool?
    /// Why the instance will never take it as it is; it is not sent again by itself.
    var refused: String?
    /// True when it was refused because it was deleted elsewhere: no change of it is taken any more.
    var gone: Bool?

    var isUnsent: Bool {
        thrownAway != true && sent != true
    }

    var refusal: TrainingRefusal? {
        refused.map { TrainingRefusal(reason: $0, isGone: gone == true) }
    }

    /// Whether a set finished at `time` still belongs to it.
    func goesOn(at time: Date) -> Bool {
        session?.goesOn(at: time) == true
    }

    /// The sets; nil when they cannot be read, as after `thrownAway`.
    var session: (any SessionDraft)? {
        switch kind {
        case .hangboard: try? JSONDecoder().decode(HangboardDraft.self, from: payload)
        case .pullups: try? JSONDecoder().decode(PullupDraft.self, from: payload)
        }
    }
}
