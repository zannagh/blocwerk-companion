import Foundation
import Observation

/// One panel's holds while they are edited, and saving them as one batch. Added holds carry their own id as clientId,
/// so resending a batch whose answer was lost adds nothing twice; after a save that stopped part way, what was saved is
/// taken in and only the rest is sent again.
@MainActor
@Observable
final class HoldEditorModel {
    let panelId: UUID
    /// Changes once, when the instance says it can cut and join a training photo's labels.
    var offers: HoldEditorOffers
    /// The instance takes pull directions and squeeze axes on a training photo's labels. Said before the first read.
    var hasLabelArrows = false
    /// The instance can end a suggested pull direction without another one.
    var endsSuggestions = false
    /// Called after a save that named a hold's product.
    @ObservationIgnored var onProductSaved: (() -> Void)?
    private let source: PanelHoldSource
    /// The saved holds as the instance has them.
    private(set) var original: [UUID: EditedHold] = [:]
    private(set) var holds: [EditedHold] = []
    private(set) var deleted: [UUID] = []
    private(set) var marked: [UUID] = []
    /// Marks the instance has that are to be taken back.
    private(set) var unmarked: [UUID] = []
    /// The instance takes pull directions, squeeze axes and products; see `SaidHoles`.
    private(set) var takesDirections = false
    /// The added holds as they were sent, until the instance has answered for them.
    private var sentAdds: [UUID: SentAdd] = [:]
    /// The saved holds in updates whose answer never came, until the instance says what it has.
    private var unanswered: [UUID: UnansweredHold] = [:]
    /// Holds this save had changes for and that somebody else removed: told once the save is over.
    private var gone: [EditedHold] = []
    /// How many kept suggestions this save did not write: somebody had ended them meanwhile.
    private var refusedKeeps = 0
    /// How many historic boulders this save brought back, over all its rounds.
    private var restored = 0
    /// A hold that another one was put on here is among those somebody else removed.
    private var isBaseGone = false
    /// A save got no answer, so the instance may have more than `original` says.
    private var isUnsure = false
    /// The changes were discarded after such a save: the holds shown may be old until they are read again.
    private(set) var needsReading = false
    var selectedId: UUID? {
        didSet {
            if selectedId != nil {
                selectionGone = false
            }
            if selectedId != oldValue {
                picks += 1
                basePick = nil
            }
        }
    }
    /// Counted up whenever another hold is picked, or none.
    private(set) var picks = 0
    /// The picked hold that waits for the one it sits on.
    var basePick: UUID?
    /// The picked hold is no longer on the panel after it was read again (deleted or merged elsewhere meanwhile).
    private(set) var selectionGone = false
    private(set) var isLoaded = false
    private(set) var isSaving = false
    var failure: String?
    var notice: String?
    private(set) var history = HoldEditorHistory()
    /// How many boulders use each hold; nil while that is not known.
    private(set) var uses: HoldUses?
    /// Boulders may use other holds since the wall was read: after a cut, a join, a re-detect, or a save that retired some or
    /// brought some back.
    private(set) var isUsesOld = false {
        didSet {
            if isUsesOld {
                uses = nil
                isUsesUnread = false
                usesAge += 1
            }
        }
    }

    /// Counted up each time the boulders may use other holds: a count that was read before that is old.
    private(set) var usesAge = 0
    /// The boulders could not be read.
    private(set) var isUsesUnread = false

    init(panelId: UUID, source: PanelHoldSource, offers: HoldEditorOffers = .wall) {
        self.panelId = panelId
        self.offers = offers
        self.source = source
    }

    var selected: EditedHold? {
        holds.first { $0.id == selectedId }
    }

    /// What a hold sits on; nil on the wall, and when that hold is not shown here.
    func base(of hold: EditedHold) -> EditedHold? {
        hold.base.holdId.flatMap { id in holds.first { $0.id == id } }
    }

    /// A finger or the keyboard is still at the picked hold.
    var isEditingSelected: Bool {
        history.isOpen || (history.typing != nil && history.typing == selectedId)
    }

    var batch: PanelHoldBatch {
        PanelHoldBatch(
            added: holds.filter(\.isNew).map(\.asAdd),
            updated: HoldPile.basesFirst(holds.compactMap { hold in
                guard !hold.isNew, let asRead = original[hold.id] else {
                    return nil
                }
                // A marked hold's old directions and product are forgotten: each it has now is sent, also one that is as before.
                let known = losesAtMark(hold.id) ? asRead.withoutForgotten : asRead
                let read = unanswered[hold.id]?.unsettled(known, for: hold) ?? known
                guard read != hold else {
                    return nil
                }
                var update = hold.update(from: read)
                update.dropProposedPull = update.dropProposedPull && endsSuggestions
                // Also with a mark, which forgets the suggestion: the instance looks before that.
                update.pullWasSuggested = update.pull != nil && hold.keepsSuggestion(of: asRead)
                return update.isEmpty ? nil : update
            }, among: holds),
            markedChanged: marked, markedUnchanged: unmarked, deleted: deleted)
    }

    var hasChanges: Bool {
        !batch.isEmpty
    }

    /// Opens a step that lasts while a finger is down: what changes until `endStep` is undone at once.
    func beginStep() {
        history.begin(snapshot)
    }

    func endStep() {
        history.end(snapshot)
    }

    /// Puts back what the open step changed.
    func cancelStep() {
        restore(history.cancel())
    }

    func undo() {
        endStep()
        restore(history.undo(from: snapshot))
    }

    func redo() {
        endStep()
        restore(history.redo(from: snapshot))
    }

    func know(_ uses: HoldUses?) {
        self.uses = isUsesOld ? nil : uses
        // Without a count, a read that failed stays failed.
        if self.uses != nil {
            isUsesUnread = false
        }
    }

    /// The boulders were read again, or could not be (nil), when `usesAge` was `age`.
    func knowAgain(_ uses: HoldUses?, age: Int) {
        guard age == usesAge else {
            return
        }
        if let uses {
            isUsesOld = false
            self.uses = uses
        }
        isUsesUnread = uses == nil
    }

    /// Reads the panel's holds. They are read again only after something changed them on the instance. What was read is
    /// left out when it is not `isWanted` any more.
    func load(isWanted: () -> Bool = { true }) async {
        isUsesOld = isUsesOld || isLoaded
        do {
            let loaded = try await source.load(panelId)
            guard isWanted() else {
                return
            }
            take(loaded)
            isLoaded = true
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = HoldEditorText.message(for: error)
        }
    }

    /// A new circle at the spot, selected.
    func add(x: Double, y: Double, look: NewHoldLook = NewHoldLook()) {
        // As the instance will say it once it is saved; without a change on the photo there may have been no update at all.
        let change = original.values.contains { $0.change != nil } ? PanelHoldChange(kind: .new, text: PanelHoldChange.newText) : nil
        var hold = EditedHold(x: min(max(x, 0), 1), y: min(max(y, 0), 1), change: change)
        look.put(on: &hold)
        record {
            holds.append(hold)
        }
        selectedId = hold.id
    }

    func change(_ id: UUID, _ edit: (inout EditedHold) -> Void) {
        guard let index = holds.firstIndex(where: { $0.id == id }) else {
            return
        }
        record {
            edit(&holds[index])
        }
    }

    /// A letter of the hold's name was typed: one visit to its field is one step, and nothing else gets into that step.
    func rename(_ id: UUID, to name: String?) {
        guard let index = holds.firstIndex(where: { $0.id == id }), holds[index].name != name else {
            return
        }
        guard history.typing != id else {
            holds[index].name = name
            return
        }
        change(id) { $0.name = name }
        history.typing = history.isOpen ? nil : id
    }

    /// The name's field was left or entered: what is typed next is a step of its own.
    func endTyping() {
        history.typing = nil
    }

    func delete(_ id: UUID) {
        guard let hold = holds.first(where: { $0.id == id }) else {
            return
        }
        record {
            holds.removeAll { $0.id == id }
            marked.removeAll { $0 == id }
            unmarked.removeAll { $0 == id }
            // A new hold that was sent may be on the wall although no answer said so: it is deleted by the id it was
            // sent with, its clientId.
            if !hold.isNew || sentAdds[id] != nil {
                deleted.append(id)
            }
            // What was put on it here is on the wall; of what sat on it before, the instance sees to that.
            for index in holds.indices where holds[index].base == .on(id) && original[holds[index].id]?.base != .on(id) {
                holds[index].base = .wall
            }
        }
        selectedId = nil
    }

    /// "Mark as changed": the hold's boulders are flagged for review when saved. A mark the instance has is taken back
    /// with the save.
    func toggleMarked(_ id: UUID) {
        record {
            if marked.contains(id) {
                marked.removeAll { $0 == id }
                eachForgetting(id) { $0.recallOldHold($1) }
            } else if unmarked.contains(id) {
                unmarked.removeAll { $0 == id }
            } else if original[id]?.isMarkedChanged == true {
                unmarked.append(id)
            } else if original[id] != nil {
                marked.append(id)
                eachForgetting(id) { $0.forgetOldHold($1) }
            }
        }
    }

    /// The hold and what was read of it, where a mark makes the instance forget.
    private func eachForgetting(_ id: UUID, _ edit: (inout EditedHold, EditedHold) -> Void) {
        if takesDirections, let read = original[id], let index = holds.firstIndex(where: { $0.id == id }) {
            edit(&holds[index], read)
        }
    }

    func discard() {
        holds = original.values.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        deleted = []
        (marked, unmarked) = ([], [])
        sentAdds = [:]
        for id in unanswered.keys {
            unanswered[id]?.discard()
        }
        needsReading = isUnsure
        selectedId = nil
        history.clear()
    }

    /// Reads the panel after a discard that could not know what the instance has. An edit begun meanwhile is left alone, and
    /// so is what `isBusy` says is under way (a cut or a join).
    func readAgain(isBusy: () -> Bool = { false }) async {
        guard canReadAgain, !isBusy() else {
            return
        }
        do {
            let loaded = try await source.load(panelId)
            guard canReadAgain, !isBusy() else {
                return
            }
            // The save may have retired boulders or brought some back.
            isUsesOld = true
            take(loaded)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            if case APIError.rateLimited = error {
                return
            }
            needsReading = !APIError.isRefusal(error)
            failure = needsReading ? HoldEditorText.mayHaveArrived : HoldEditorText.message(for: error)
        }
    }

    var canReadAgain: Bool {
        needsReading && !hasChanges && !history.isOpen && !isSaving
    }

    func save() async {
        let batch = batch
        guard !batch.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        // What the save before this one did says nothing about this one.
        notice = nil
        restored = 0
        // Whatever the instance wrote cannot be undone here, so a save ends the history.
        defer {
            isSaving = false
            history.clear()
            // Also after a failed save: it may have arrived.
            if batch.updated.contains(where: { $0.productId != nil }) {
                onProductSaved?()
            }
            if restored > 0, notice == nil {
                notice = HoldEditorText.savedSoFar(restored: restored)
            }
            if !gone.isEmpty {
                failure = [HoldEditorText.gone(gone), failure].compactMap(\.self).joined(separator: " ")
                gone = []
            }
            if refusedKeeps > 0 {
                failure = [HoldEditorText.suggestionGone(refusedKeeps), failure].compactMap(\.self).joined(separator: " ")
                refusedKeeps = 0
            }
            if isBaseGone {
                failure = [HoldEditorText.baseGone, failure].compactMap(\.self).joined(separator: " ")
                isBaseGone = false
            }
        }
        do {
            let added = holds.filter(\.isNew)
            for hold in added {
                sentAdds[hold.id, default: SentAdd(hold)].send(hold)
            }
            guard let saved = try await send(batch) else {
                return
            }
            // Said even if the second save below fails: the boulders are retired or back.
            if !saved.retired.isEmpty || restored > 0 {
                notice = HoldEditorText.saved(retired: saved.retired, restored: restored)
            }
            // An older instance leaves out part of an added hold, and one that had it already the changes since. If this
            // fails, that part stays an unsaved change.
            let clashes = complete(added, savedIds: saved.savedIds)
            if hasChanges, try await send(self.batch) == nil {
                return
            }
            notice = HoldEditorText.saved(retired: saved.retired, restored: restored)
            failure = clashes == 0 ? nil : HoldEditorText.changedMeanwhile(stale: 0, clashes: clashes)
        } catch {
            failure = HoldEditorText.message(for: error)
        }
    }

    /// Sends a batch and takes in what the instance made of it; nil when it stopped part way or nothing was left to send.
    /// The rest is sent again, at most `more` times, when it stopped only at holds that an update of ours without an answer
    /// had changed, or at holds somebody else removed.
    private func send(_ batch: PanelHoldBatch, more: Int = 2) async throws -> PanelHoldSaved? {
        let outcome: PanelHoldOutcome
        do {
            outcome = try await self.outcome(of: batch)
        } catch where more > 0 && APIError.isRefusal(error) && !APIError.isAboutTheCaller(error) {
            guard try await dropGone(from: batch, refusal: error) else {
                throw error
            }
            failure = nil
            return hasChanges ? try await send(self.batch, more: more - 1) : nil
        }
        switch outcome {
        case .saved(let saved):
            takeSaved(saved)
            countRefusedKeeps(batch.updated)
            settle()
            knowBoulders(retired: saved.retired, restored: saved.restoredBoulders)
            return saved
        case .stopped(let stopped):
            let added = holds.filter(\.isNew)
            takeProgress(stopped.saved)
            knowBoulders(retired: stopped.saved.retired, restored: stopped.saved.restoredBoulders)
            failure = stopped.message
            let canGoOn = await takeKept(stopped)
            countRefusedKeeps(batch.updated.filter { stopped.saved.updated.contains($0.id) })
            let clashes = complete(added, savedIds: stopped.saved.savedIds)
            if clashes > 0 {
                failure = [failure, HoldEditorText.changedMeanwhile(stale: 0, clashes: clashes)].compactMap(\.self).joined(separator: " ")
            }
            if canGoOn, clashes == 0, !hasChanges {
                failure = nil
            }
            guard canGoOn, clashes == 0, more > 0, hasChanges, let rest = try await send(self.batch, more: more - 1) else {
                return nil
            }
            return PanelHoldSaved(savedIds: rest.savedIds, retired: stopped.saved.retired + rest.retired, holds: rest.holds)
        }
    }

    /// A kept suggestion that somebody had ended is no error to the instance: only its holds say that it was not written.
    private func countRefusedKeeps(_ written: [PanelHoldUpdate]) {
        refusedKeeps += written.count { update in
            guard update.pullWasSuggested, let sent = update.pull ?? nil, let hold = holds.first(where: { $0.id == update.id }) else {
                return false
            }
            return hold.pull?.pointsLike(sent) != true
        }
    }

    private func knowBoulders(retired: [RetiredBoulder], restored count: Int?) {
        restored += count ?? 0
        isUsesOld = isUsesOld || !retired.isEmpty || (count ?? 0) > 0
    }

    private func outcome(of batch: PanelHoldBatch) async throws -> PanelHoldOutcome {
        do {
            return try await source.save(panelId, batch)
        } catch {
            if !APIError.isRefusal(error) {
                isUnsure = true
                let sent = Set(batch.updated.map(\.id) + batch.markedChanged + batch.markedUnchanged)
                let directed = Set(batch.updated.filter(\.sendsForgettable).map(\.id))
                for hold in holds where sent.contains(hold.id) {
                    unanswered[hold.id, default: UnansweredHold()].add(
                        hold, isMarked: batch.markedChanged.contains(hold.id),
                        isUnmarked: batch.markedUnchanged.contains(hold.id), isDirected: directed.contains(hold.id))
                }
            }
            throw error
        }
    }

    /// The instance refuses a whole batch with a change for a hold that is gone. Reads the panel and lets go of the holds it
    /// no longer has; false when none of the batch's is among them, so that it was refused for something else.
    private func dropGone(from batch: PanelHoldBatch, refusal: any Error) async throws -> Bool {
        let named = Set(batch.updated.map(\.id) + batch.markedChanged + batch.markedUnchanged)
        guard !named.isEmpty else {
            return false
        }
        let live: Set<UUID>
        do {
            live = Set(try await source.load(panelId).map(\.id))
        } catch {
            // The panel is not as it is shown, or may not be: a discard has to read it.
            isUnsure = true
            throw APIError.rejected(message: HoldEditorText.message(for: refusal) + " " + HoldEditorText.notReadAgain)
        }
        let lost = holds.filter { !$0.isNew && !live.contains($0.id) }
        guard lost.contains(where: { named.contains($0.id) }) else {
            return false
        }
        gone += lost.filter { named.contains($0.id) }
        for id in lost.map(\.id) {
            original[id] = nil
            unanswered[id] = nil
            marked.removeAll { $0 == id }
            unmarked.removeAll { $0 == id }
        }
        holds.removeAll { !$0.isNew && !live.contains($0.id) }
        dropGoneBases()
        isUsesOld = true
        dropGoneSelection()
        return true
    }

    /// Lets go of what was put on a hold that is not there any more; false when there was nothing of the kind.
    @discardableResult
    private func dropGoneBases() -> Bool {
        let free = HoldPile.withoutGoneBases(holds, read: original)
        guard free != holds else {
            return false
        }
        holds = free
        isBaseGone = true
        return true
    }

    /// Puts on again what the instance's holds lack of the ones just added; how many clashed with someone else's change.
    private func complete(_ added: [EditedHold], savedIds: [String: UUID]) -> Int {
        let progress = PanelHoldProgress(savedIds: savedIds)
        var clashes = 0
        for hold in added {
            guard let id = progress.savedId(of: hold.id), let index = holds.firstIndex(where: { $0.id == id }) else {
                continue
            }
            var hold = hold
            hold.base = hold.base.renamed(progress)
            // The instance left out a base that is gone: it is not asked for again.
            if let base = hold.base.holdId, !holds.contains(where: { $0.id == base }) {
                hold.base = .undecided
                isBaseGone = true
            }
            var sent = sentAdds.removeValue(forKey: hold.id) ?? SentAdd(hold)
            sent.rename(progress)
            let (whole, clashed) = hold.completing(holds[index], sent: sent)
            clashes += clashed ? 1 : 0
            holds[index] = whole
        }
        return clashes
    }

    /// The instance has said what it has.
    private func settle() {
        unanswered = [:]
        isUnsure = false
        needsReading = false
    }

    private func take(_ loaded: [PanelHold]) {
        let edited = loaded.map(EditedHold.init)
        original = Dictionary(uniqueKeysWithValues: edited.map { ($0.id, $0) })
        holds = edited
        takesDirections = (offers.directions || hasLabelArrows) && !loaded.isEmpty && loaded.allSatisfy(\.$shapeHoles)
        settle()
        deleted = []
        (marked, unmarked) = ([], [])
        history.clear()
        dropGoneSelection()
    }

    /// The instance's holds after the save; a source that sends none (the fixtures) keeps the edited ones as saved.
    private func takeSaved(_ saved: PanelHoldSaved) {
        guard saved.holds.isEmpty else {
            // A hold added and picked keeps being picked under the id the instance gave it.
            if let picked = selectedId, let id = PanelHoldProgress(savedIds: saved.savedIds).savedId(of: picked) {
                selectedId = id
            }
            take(saved.holds)
            return
        }
        takeProgress(PanelHoldProgress(
            savedIds: saved.savedIds, updated: holds.filter { !$0.isNew }.map(\.id), markedChanged: marked,
            markedUnchanged: unmarked, deleted: deleted))
    }

    /// What a stopped save wrote stays written: added holds take their saved ids, written states become the saved ones.
    private func takeProgress(_ progress: PanelHoldProgress) {
        holds = holds.map { hold in
            guard hold.isNew, let id = progress.savedId(of: hold.id) else {
                return hold
            }
            original[id] = (sentAdds[hold.id]?.first ?? hold).saved(as: id)
            if selectedId == hold.id {
                selectedId = id
            }
            return hold.saved(as: id)
        }
        rename(progress)
        for id in progress.updated {
            original[id] = holds.first { $0.id == id }
        }
        for id in progress.markedChanged where losesAtMark(id) && !progress.updated.contains(id) {
            original[id] = original[id]?.withoutForgotten
        }
        let takenBack = progress.markedUnchanged ?? []
        knowMarks(progress.markedChanged, true)
        knowMarks(takenBack, false)
        marked.removeAll { progress.markedChanged.contains($0) }
        unmarked.removeAll { takenBack.contains($0) }
        let gone = Set(progress.deleted + progress.alreadyGone)
        deleted.removeAll { gone.contains($0) }
        for id in gone {
            original[id] = nil
        }
    }

    /// The instance has these marks now, or no longer; an instance that says nothing of marks stays that way.
    private func knowMarks(_ ids: [UUID], _ isMarked: Bool) {
        for id in ids where original[id]?.isMarkedChanged != nil {
            original[id]?.isMarkedChanged = isMarked
            if let index = holds.firstIndex(where: { $0.id == id }) {
                holds[index].isMarkedChanged = isMarked
            }
        }
    }

    /// What sits on a hold that was added here sits on it under its saved id.
    private func rename(_ progress: PanelHoldProgress) {
        for index in holds.indices {
            holds[index].base = holds[index].base.renamed(progress)
        }
        for id in progress.savedIds.values {
            if let base = original[id]?.base {
                original[id]?.base = base.renamed(progress)
            }
        }
        for id in sentAdds.keys {
            sentAdds[id]?.rename(progress)
        }
        for id in unanswered.keys {
            unanswered[id]?.rename(progress)
        }
    }

    /// After a stopped save, what the instance has now: the panel read again, and for holds someone changed meanwhile
    /// (a 409) their state as the answer gives it. A written hold takes its stored state; an edit not written yet is put
    /// on top of the stored state (only the fields the reader changed, on the new revision, so nobody's change is sent
    /// back over); a hold gone there leaves. A hold the instance did not say anything about keeps the edit on the state
    /// (and revision) it was made on, so the next save is refused again rather than overwriting. True when it stopped only
    /// at holds nobody but us had changed, by an update whose answer never came, or at holds that are gone.
    private func takeKept(_ stopped: PanelHoldStopped) async -> Bool {
        let progress = stopped.saved
        let fresh = try? await source.load(panelId)
        if fresh == nil {
            // Not known how much of the added holds was stored: the rest counts as unsaved.
            for id in progress.savedIds.values {
                original[id] = original[id]?.bare
            }
        }
        var server: [UUID: EditedHold] = [:]
        for hold in (fresh ?? []) + (stopped.current ?? []) {
            server[hold.id] = EditedHold(hold)
        }
        let written = Set(progress.updated + Array(progress.savedIds.values))
        let lost = fresh == nil ? [] : holds.filter {
            !$0.isNew && server[$0.id] == nil && (original[$0.id] != $0 || marked.contains($0.id) || unmarked.contains($0.id))
        }
        gone += lost
        isUsesOld = isUsesOld || !lost.isEmpty
        let losesBase = fresh != nil && holds.contains { hold in
            guard let base = hold.base.holdId, hold.base != original[hold.id]?.base else {
                return false
            }
            return server[base] == nil && !holds.contains { $0.isNew && $0.id == base }
        }
        // Then that is why it stopped, and it is told in our own words.
        let reason = lost.isEmpty && !losesBase ? stopped.message : nil
        failure = reason
        var clashes = 0
        var own = Set<UUID>()
        var merged: [EditedHold] = holds.compactMap { hold in
            guard !hold.isNew else {
                return hold
            }
            guard let now = server[hold.id] else {
                return fresh == nil ? hold : nil
            }
            guard !written.contains(hold.id), let asRead = original[hold.id] else {
                return now
            }
            let read = losesAtMark(hold.id) ? asRead.forgotten(asIn: now) : asRead
            var base = read
            var isPutBack = false
            if let sent = unanswered[hold.id] {
                let accounted = sent.accounted(read, for: now)
                if HoldPart.all.allSatisfy({ $0.isSame(accounted, now) }) {
                    own.insert(hold.id)
                }
                base = sent.base(accounted, read: read, for: hold)
                isPutBack = sent.isPutBack(
                    hold, read: losesAtMark(hold.id) ? asRead.withoutForgotten : asRead, now: now)
            }
            let (replayed, clashed) = hold.replayed(from: base, onto: now)
            clashes += clashed || isPutBack ? 1 : 0
            return replayed
        }
        if let fresh {
            let known = Set(merged.map(\.id)).union(deleted)
            merged += fresh.filter { !known.contains($0.id) }.map(EditedHold.init)
            original = original.filter { server[$0.key] != nil }
            // Not a sent add's: the panel lists that hold under another id, or not yet.
            deleted.removeAll { server[$0] == nil && sentAdds[$0] == nil }
            marked.removeAll { server[$0] == nil }
            // Also one somebody else took back meanwhile, or we did in a save whose answer was lost.
            unmarked.removeAll { server[$0]?.isMarkedChanged != true }
            // Only an added hold that is still to be stored can be there without our knowing.
            isUnsure = holds.contains(where: \.isNew)
            needsReading = false
        }
        original.merge(server) { _, now in now }
        unanswered = unanswered.filter { server[$0.key] == nil }
        holds = merged
        dropGoneBases()
        dropGoneSelection()
        let stale = progress.stale ?? []
        let others = stale.filter { !own.contains($0) }
        if !others.isEmpty || clashes > 0 {
            let meanwhile = HoldEditorText.changedMeanwhile(stale: others.count, clashes: clashes)
            // Of a 409's own message only the reasons for refused holds are not in this one; after another stop, why it
            // stopped stays first.
            let why = stale.isEmpty ? [reason].compactMap(\.self) : stopped.refusals
            failure = (why + [meanwhile]).joined(separator: " ")
        } else if !stale.isEmpty, !stopped.refusals.isEmpty {
            failure = stopped.refusals.joined(separator: " ")
        }
        return (!stale.isEmpty || !lost.isEmpty || losesBase) && others.isEmpty && clashes == 0 && stopped.refusals.isEmpty
    }

    var snapshot: HoldEditorSnapshot {
        HoldEditorSnapshot(holds: holds, deleted: deleted, marked: marked, unmarked: unmarked)
    }

    /// An edit of its own is a step; one inside an open step belongs to that.
    private func record(_ edit: () -> Void) {
        let isPart = history.isOpen
        beginStep()
        edit()
        if !isPart {
            endStep()
        }
    }

    private func restore(_ state: HoldEditorSnapshot?) {
        guard let state else {
            return
        }
        holds = state.holds
        deleted = state.deleted
        (marked, unmarked) = (state.marked, state.unmarked)
        if let selectedId, !holds.contains(where: { $0.id == selectedId }) {
            self.selectedId = nil
        }
    }

    /// A picked hold the panel no longer has is unpicked, and the editor says why.
    private func dropGoneSelection() {
        if let selectedId, !holds.contains(where: { $0.id == selectedId }) {
            self.selectedId = nil
            selectionGone = true
        }
    }
}
