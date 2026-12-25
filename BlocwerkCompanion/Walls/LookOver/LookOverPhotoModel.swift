import Observation
import UIKit

/// The missing holds one after the other on their panels' photos: what is read for a panel, what was tapped, and the
/// answers, which go the look-over's own way.
@MainActor
@Observable
final class LookOverPhotoModel {
    let deck: LookOverDeckModel
    private(set) var walk: LookOverWalk
    private(set) var panels: [UUID: LookOverPanelState] = [:]
    private(set) var holds: [UUID: [LookOverPanelHold]] = [:]
    private(set) var sizes: [UUID: CGSize] = [:]
    private(set) var place: LookOverPlace?
    var showsHint = true
    /// The reading of the findings a panel's holds belong to.
    @ObservationIgnored private var readAt: [UUID: Int] = [:]

    init(deck: LookOverDeckModel, start: LookOverFinding, scope: LookOverScope) {
        self.deck = deck
        walk = LookOverWalk(deck.listing.listed(scope).filter(\.canPointAtPhoto).map(\.id), startingAt: start.id)
    }

    var current: LookOverFinding? {
        walk.current.flatMap { id in deck.listing.findings.first { $0.id == id && $0.canPointAtPhoto } }
    }

    var canAnswer: Bool {
        !deck.isBusy && !deck.isStale
    }

    /// The asked hold as it lies on the photo, where it was.
    func old(_ f: LookOverFinding) -> LookOverPanelHold? {
        f.panelId.flatMap { holds[$0] }?.first { $0.id == f.details.holdId }
    }

    /// What was tapped, as it is outlined: the hold, or the missing one moved to the spot.
    func marked(_ f: LookOverFinding) -> LookOverPanelHold? {
        switch place {
        case .hold(let id): f.panelId.flatMap { holds[$0] }?.first { $0.id == id }
        case .spot(_, let x, let y): old(f)?.moved(x: x, y: y)
        case nil: nil
        }
    }

    /// `point` is in shares of the photo.
    func tap(_ point: CGPoint) {
        guard canAnswer, let f = current, let panelId = f.panelId, let old = old(f) else {
            return
        }
        showsHint = false
        let tap = LookOverSpot.tap(
            at: point, holds: holds[panelId] ?? [], asked: old.id, size: sizes[panelId], canReassign: f.details.canReassign)
        switch tap {
        case .hold(let id): place = .hold(id)
        case .spot: place = .spot(panelId: panelId, x: point.x, y: point.y)
        case .blocked:
            place = nil
            showsHint = true
        case .outside: break
        }
    }

    func cancel() {
        place = nil
    }

    func skip() {
        walk.skip()
        turned()
    }

    /// After the findings were read: what was answered is left behind.
    func follow() {
        let before = walk.current
        walk.keep(Set(deck.listing.findings.filter(\.canPointAtPhoto).map(\.id)))
        if walk.current != before {
            turned()
        }
    }

    /// True when that was the last one and there is nothing to say about it.
    func answer(_ f: LookOverFinding, _ kind: LookOverAnswerKind, place: LookOverPlace? = nil, client: APIClient?) async -> Bool {
        self.place = nil
        await deck.answer(f, kind, place: place, client: client)
        follow()
        return walk.current == nil && deck.failure == nil
    }

    /// The panel's holds, size and photo; the holds anew after each reading of the findings, the photo once. A size that
    /// does not come leaves the known one, and is asked for again: without it a tap beside a hold is taken for bare wall.
    func read(_ panelId: UUID, client: APIClient?, photo: (UUID) async -> UIImage?) async {
        let reading = deck.readings
        guard let client, readAt[panelId] != reading else {
            return
        }
        do {
            let read = try await client.lookOverHolds(deck.wallId, panelId: panelId)
            let size = try? await client.lookOverPanelSize(deck.wallId, panelId: panelId)
            guard !Task.isCancelled else {
                return
            }
            sizes[panelId] = size ?? sizes[panelId]
            holds[panelId] = read
        } catch APIError.status(404) {
            panels[panelId] = .unsupported
            return
        } catch {
            if !Task.isCancelled {
                panels[panelId] = .failed(LookOverFailure.message(for: error))
            }
            return
        }
        let done = sizes[panelId] == nil ? nil : reading
        if case .shown = panels[panelId] {
            readAt[panelId] = done
            return
        }
        panels[panelId] = .loading
        let image = await photo(panelId)
        if !Task.isCancelled {
            panels[panelId] = image.map { .shown($0) } ?? .noPhoto
            readAt[panelId] = done
        }
    }

    private func turned() {
        place = nil
        showsHint = true
    }
}
