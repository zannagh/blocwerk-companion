import Foundation
import Observation

/// A wall update being prepared: the wall's panels, the photos on this iPhone, and the question about each.
@MainActor
@Observable
final class PanelPhotosModel {
    let wallId: UUID
    private(set) var wall: WallDocument?
    /// Set when the wall is shown as saved, because the instance could not be reached.
    private(set) var savedAt: Date?
    private(set) var draft: PanelPhotoDraft
    private(set) var isLoading = true
    /// Another account's photos are in this wall's folder; they are neither shown nor overwritten.
    private(set) var isSomebodyElses = false
    var failure: String?
    /// The photo the question is about.
    private(set) var asked: String?
    private(set) var guess: PanelGuess?
    /// What the reader tapped in the question; the guess until then.
    var selected: PanelCell?
    private(set) var sentCount: Int?
    private(set) var isSent = false

    @ObservationIgnored var store: PanelPhotoStore?
    @ObservationIgnored var matcher: any PanelImageMatching = VisionPanelImageMatcher()
    /// The earlier answer of a photo the reader asked to change.
    @ObservationIgnored private var earlier: [String: PanelCell] = [:]

    init(wallId: UUID) {
        self.wallId = wallId
        draft = PanelPhotoDraft(wallId: wallId)
    }

    var plan: PanelPhotoPlan? {
        wall.map { PanelPhotoPlan(wall: $0, draft: draft) }
    }

    var isSending: Bool { sentCount != nil }

    func load(_ source: (any WallDataSource)?, reader: UUID?) async {
        guard let source else {
            return
        }
        if store == nil {
            store = PanelPhotoStore(partition: source.cacheIdentity, wallId: wallId)
            readDraft(reader: reader)
        }
        await reload(source)
        isLoading = false
    }

    private func reload(_ source: any WallDataSource) async {
        do {
            let data = try await source.wall(wallId)
            wall = data.wall
            savedAt = data.savedAt
        } catch {
            failure = (error as? WallDataError)?.errorDescription
                ?? "The wall could not be read. Open it once while online, then it also works offline."
        }
    }

    private func readDraft(reader: UUID?) {
        guard let stored = store?.load() else {
            draft.ownerId = reader
            return
        }
        guard stored.belongs(to: reader) else {
            isSomebodyElses = true
            return
        }
        draft = stored
        draft.ownerId = stored.ownerId ?? reader
        store?.sweep(keeping: draft)
    }

    /// Deletes another account's photos, so this account can start.
    func replaceSomebodyElses(reader: UUID?) {
        store?.discard()
        draft = PanelPhotoDraft(wallId: wallId, ownerId: reader)
        isSomebodyElses = false
    }

    // MARK: Photos

    func add(_ data: Data) async {
        guard let store else {
            return
        }
        do {
            let name = try store.add(try await PanelPhotoImage.jpeg(data))
            change { $0.waiting.append(name) }
        } catch {
            failure = error as? UploadPrepareError == nil
                ? "The photo could not be saved on this iPhone." : "That photo could not be used. Try another one."
        }
    }

    /// Asks about the oldest photo without an answer.
    func askNext(_ source: (any WallDataSource)?, shown: () -> Void = {}) async {
        asked = draft.waiting.first
        guess = nil
        selected = nil
        guard let asked, let plan else {
            return
        }
        if let cell = earlier[asked] {
            guess = PanelGuess(cell: cell, reason: .earlier)
        } else {
            guess = PanelGuesser.guess(plan: plan, distances: [:])
        }
        selected = guess?.cell
        shown()
        if earlier[asked] == nil {
            await compare(asked, plan: plan, source: source)
        }
    }

    /// Looks for a clearly similar old photo; a panel the reader tapped meanwhile stays.
    private func compare(_ photo: String, plan: PanelPhotoPlan, source: (any WallDataSource)?) async {
        guard let source, let store, plan.open.count > 1 else {
            return
        }
        let first = guess
        let references = await references(plan, source: source)
        let distances = await matcher.distances(from: store.url(photo), to: references)
        guard asked == photo, selected == first?.cell else {
            return
        }
        guess = PanelGuesser.guess(plan: plan, distances: distances)
        selected = guess?.cell
    }

    private func references(_ plan: PanelPhotoPlan, source: any WallDataSource) async -> [PanelCell: Data] {
        var found: [PanelCell: Data] = [:]
        for place in plan.livePlaces {
            guard let sha = place.sha, let image = await WallImageCache.shared.image(
                wallId: wallId, sha: sha, widths: WallPhotoWidths.card, source: source)
            else {
                continue
            }
            found[place.cell] = image.image.jpegData(compressionQuality: 0.9)
        }
        return found
    }

    func stopAsking() {
        asked = nil
    }

    // MARK: Answers

    /// The reader confirmed `selected` for the photo asked about.
    func confirm() {
        guard let photo = asked, let cell = selected, let place = plan?.place(cell) else {
            return
        }
        let replaced = draft.answer(for: cell)
        let saved = change { draft in
            draft.waiting.removeAll { $0 == photo }
            draft.answers.removeAll { $0.cell == cell }
            draft.kept.remove(cell)
            draft.answers.append(PanelPhotoAnswer(cell: cell, file: photo, basedOnSha: place.sha))
        }
        guard saved else {
            return
        }
        earlier[photo] = nil
        if let replaced {
            store?.remove(replaced.file)
        }
        asked = nil
    }

    /// Throws away the photo asked about, to take it again.
    func dropAsked() {
        guard let photo = asked, change({ $0.waiting.removeAll { $0 == photo } }) else {
            return
        }
        store?.remove(photo)
        asked = nil
    }

    /// Asks again which panel this photo is for.
    func changePanel(_ cell: PanelCell) {
        guard let answer = draft.answer(for: cell) else {
            return
        }
        earlier[answer.file] = cell
        change { draft in
            draft.answers.removeAll { $0.cell == cell }
            draft.waiting.insert(answer.file, at: 0)
        }
    }

    func removePhoto(_ cell: PanelCell) {
        guard let answer = draft.answer(for: cell), change({ $0.answers.removeAll { $0.cell == cell } }) else {
            return
        }
        store?.remove(answer.file)
    }

    /// The panel keeps its old photo in this update, or not any more.
    func setKept(_ cell: PanelCell, _ kept: Bool) {
        change { draft in
            if kept {
                draft.kept.insert(cell)
            } else {
                draft.kept.remove(cell)
            }
        }
    }

    // MARK: Sending

    func send(_ source: (any WallDataSource)?, sender make: (any WallDataSource, PanelPhotoStore, [PanelCell]) -> PanelUpdateSender) async {
        guard let source, let store, !isSending else {
            return
        }
        failure = nil
        sentCount = 0
        defer { sentCount = nil }
        await reload(source)
        guard failure == nil, savedAt == nil, let plan else {
            failure = PanelUpdateError.offline.errorDescription
            return
        }
        guard plan.blockers.isEmpty else {
            failure = plan.blockers.first
            return
        }
        do {
            try await make(source, store, plan.livePlaces.map(\.cell)).send(
                draft, progress: { sentCount = $0 }, changed: { try keep($0) })
            store.discard()
            draft = PanelPhotoDraft(wallId: wallId, ownerId: draft.ownerId)
            isSent = true
        } catch {
            failure = (error as? PanelUpdateError)?.errorDescription ?? "The photos could not be sent. Try again."
        }
    }

    private func keep(_ changed: PanelPhotoDraft) throws {
        draft = changed
        try store?.save(changed)
    }

    /// Changes the draft only when it could be kept on disk.
    @discardableResult
    private func change(_ work: (inout PanelPhotoDraft) -> Void) -> Bool {
        var changed = draft
        work(&changed)
        do {
            try keep(changed)
            isSent = false
            return true
        } catch {
            failure = "This could not be saved on this iPhone."
            return false
        }
    }
}
