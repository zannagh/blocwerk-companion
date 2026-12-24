import Foundation
import Observation

/// The pill's state over time: the latest snapshot, and the bubbles its changes raise (offline, online, uploaded, some
/// refused). Anything can also show a passing message with `flash`.
@MainActor
@Observable
final class SyncStatusModel {
    private(set) var snapshot = SyncSnapshot()
    private(set) var bubble: SyncBubble?
    var isExpanded = false

    @ObservationIgnored private var expiry: Task<Void, Never>?
    @ObservationIgnored private var hasSnapshot = false
    @ObservationIgnored var wait: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    var pill: SyncPillState? {
        let state = SyncPillState.make(snapshot: snapshot, bubble: bubble)
        return state
    }

    /// Takes a new reading; a change of connection or queue raises its bubble.
    func update(_ next: SyncSnapshot) {
        let before = snapshot
        snapshot = next
        defer { hasSnapshot = true }
        guard hasSnapshot else {
            return
        }
        if next.rejected.count > before.rejected.count {
            show(.conflict(next.rejected.count))
        } else if next.isOnline != before.isOnline {
            show(next.isOnline ? (next.pending > 0 ? .uploading(next.pending) : .online) : .offline)
        } else if before.pending > 0, next.pending == 0, next.isOnline, next.isSignedIn, next.rejected.count <= before.rejected.count {
            show(.uploaded(before.pending))
        }
        if pill?.isOpenable != true {
            isExpanded = false
        }
    }

    /// A passing message from anywhere in the app ("TopLogger synced").
    func flash(_ label: String, tone: SyncTone = .ok, lifetime: TimeInterval = 4) {
        show(SyncBubble(kind: .online, label: label, tone: tone, detail: "", lifetime: lifetime))
    }

    /// Shows the next of the queued sentences once the one before has had its time; returns it when shown.
    @discardableResult
    func showNotice(from take: () -> String?) -> String? {
        guard bubble?.kind != .notice, let sentence = take() else {
            return nil
        }
        show(.notice(sentence))
        return sentence
    }

    private func show(_ next: SyncBubble) {
        // A sentence of the instance gives way only to a refusal or a lost connection during its time.
        if bubble?.kind == .notice, next.kind != .conflict, next.kind != .offline {
            return
        }
        // A refusal gives way only to a change of connection or a newer refusal.
        if let current = bubble, current.kind == .conflict, next.kind == .uploaded {
            return
        }
        bubble = next
        expiry?.cancel()
        expiry = Task { [weak self, wait] in
            guard (try? await wait(.seconds(next.lifetime))) != nil else {
                return
            }
            self?.bubble = nil
        }
    }
}
