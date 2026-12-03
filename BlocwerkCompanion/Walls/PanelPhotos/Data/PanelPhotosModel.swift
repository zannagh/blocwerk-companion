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
    var draft: PanelPhotoDraft
    private(set) var isLoading = true
    /// Photos that are not (known to be) the reader's are neither shown nor overwritten.
    private(set) var access = PanelPhotoAccess.mine
    var failure: String?
    /// The photo the question is about.
    private(set) var asked: String?
    /// The question has been on screen long enough that a tap is meant for it.
    private(set) var isReady = false
    private(set) var guess: PanelGuess?
    /// The panel the confirm button names: the reader's tap, else the guess.
    private(set) var selected: PanelCell?
    var sentCount: Int?
    /// Photos being made ready, which are not in the draft yet.
    private(set) var addsRunning = 0

    @ObservationIgnored var store: PanelPhotoStore?
    @ObservationIgnored var matcher: any PanelImageMatching = VisionPanelImageMatcher()
    /// How long a new question ignores taps meant for the one before.
    @ObservationIgnored var readyDelay = Duration.milliseconds(700)
    /// How long the question waits for the picture match.
    @ObservationIgnored var matchLimit = Duration.seconds(4)
    /// The earlier answer of a photo the reader asked to change.
    @ObservationIgnored private var earlier: [String: PanelCell] = [:]
    /// Counts the questions, so a late result never reaches another one.
    @ObservationIgnored private var question = 0

    init(wallId: UUID) {
        self.wallId = wallId
        draft = PanelPhotoDraft(wallId: wallId)
    }

    var plan: PanelPhotoPlan? {
        wall.map { PanelPhotoPlan(wall: $0, draft: draft) }
    }

    var isSending: Bool { sentCount != nil }

    func load(_ source: (any WallDataSource)?, reader: PanelPhotoOwner) async {
        guard let source else {
            return
        }
        if store == nil {
            store = PanelPhotoStore(partition: source.cacheIdentity, wallId: wallId)
        }
        if isSending {
            access = draft.owner?.access(for: reader) ?? .unknown
        } else {
            readDraft(reader: reader)
        }
        if access != .mine {
            stopAsking()
        }
        await reload(source)
        isLoading = false
    }

    func reload(_ source: any WallDataSource) async {
        do {
            let data = try await source.wall(wallId)
            wall = data.wall
            savedAt = data.savedAt
        } catch {
            failure = (error as? WallDataError)?.errorDescription
                ?? "The wall could not be read. Open it once while online, then it also works offline."
        }
    }

    private func readDraft(reader: PanelPhotoOwner) {
        draft = PanelPhotoDraft(wallId: wallId, owner: reader)
        access = .mine
        guard let stored = store?.load() else {
            return
        }
        access = stored.owner?.access(for: reader) ?? .unknown
        guard access == .mine else {
            return
        }
        draft = stored
        draft.owner = PanelPhotoOwner(accountId: reader.accountId ?? stored.owner?.accountId, keyTag: reader.keyTag)
        // A photo being added is not in the draft yet.
        if addsRunning == 0 {
            store?.sweep(keeping: draft)
        }
    }

    /// Deletes all photos of this wall from this iPhone: after a send, or another account's.
    func deleteAll(reader: PanelPhotoOwner) {
        guard !isSending, access != .unknown else {
            return
        }
        store?.discard()
        draft = PanelPhotoDraft(wallId: wallId, owner: reader)
        access = .mine
        asked = nil
    }

    /// After a sign-out: nothing can be written any more, which also stops a running send.
    func forget() {
        store = nil
        asked = nil
        draft = PanelPhotoDraft(wallId: wallId)
    }

    // MARK: Photos

    func add(_ data: Data) async {
        guard let store, access == .mine else {
            return
        }
        addsRunning += 1
        defer { addsRunning -= 1 }
        do {
            let name = try store.add(try await PanelPhotoImage.jpeg(data))
            change(whileSending: true) { $0.waiting.append(name) }
        } catch {
            failure = error as? UploadPrepareError == nil
                ? "The photo could not be saved on this iPhone." : "That photo could not be used. Try another one."
        }
    }

    /// Asks about the oldest photo without an answer. The suggestion comes once, when the pictures were compared, and
    /// never replaces a panel the reader tapped.
    func askNext(_ source: (any WallDataSource)?, shown: () -> Void = {}) async {
        question += 1
        let current = question
        asked = draft.waiting.first
        guess = nil
        selected = nil
        isReady = false
        guard let photo = asked, let plan else {
            return
        }
        shown()
        let ready = Task {
            try? await Task.sleep(for: readyDelay)
            if question == current {
                isReady = true
            }
        }
        let found: PanelGuess? = if let cell = earlier[photo] {
            PanelGuess(cell: cell, reason: .earlier)
        } else {
            PanelGuesser.guess(plan: plan, distances: await distances(photo, plan: plan, source: source))
        }
        await ready.value
        guard question == current else {
            return
        }
        guess = found
        if selected == nil {
            selected = found?.preselected
        }
    }

    /// How different the photo is from each old photo; nothing when that takes too long (a slow connection).
    private func distances(
        _ photo: String, plan: PanelPhotoPlan, source: (any WallDataSource)?
    ) async -> [PanelCell: Double] {
        guard let source, let store, plan.livePlaces.count > 1 else {
            return [:]
        }
        let (results, result) = AsyncStream.makeStream(of: [PanelCell: Double].self)
        let compare = Task {
            let references = await references(plan, source: source)
            result.yield(await matcher.distances(from: store.url(photo), to: references))
        }
        let limit = Task {
            try? await Task.sleep(for: matchLimit)
            result.yield([:])
        }
        defer {
            compare.cancel()
            limit.cancel()
        }
        var first = results.makeAsyncIterator()
        return await first.next() ?? [:]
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
        question += 1
        asked = nil
    }

    // MARK: Answers

    /// The reader tapped a panel: no suggestion changes it any more.
    func choose(_ cell: PanelCell) {
        selected = cell
    }

    /// The reader confirmed `selected` for the photo asked about.
    func confirm() {
        guard isReady, let photo = asked, let cell = selected, let place = plan?.place(cell) else {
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
        guard isReady, let photo = asked, change({ $0.waiting.removeAll { $0 == photo } }) else {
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

    /// Changes the draft only when it could be kept on disk. While photos are sent, only new ones may be added.
    @discardableResult
    func change(whileSending: Bool = false, _ work: (inout PanelPhotoDraft) -> Void) -> Bool {
        guard access == .mine, whileSending || !isSending else {
            return false
        }
        var changed = draft
        work(&changed)
        changed.sentAt = nil
        do {
            try keep(changed)
            return true
        } catch {
            failure = "This could not be saved on this iPhone."
            return false
        }
    }

    func keep(_ changed: PanelPhotoDraft) throws {
        guard let store else {
            throw PanelUpdateError.refused("This iPhone was signed out.")
        }
        try store.save(changed)
        draft = changed
    }
}
