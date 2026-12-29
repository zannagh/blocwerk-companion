import Foundation
import Observation

/// The hold editor's merge and split tools: pick the two holds (or draw the cut), see the preview, make it, and undo
/// the last one by its batch. Each change is saved at once on the instance, so the panel's holds are read again after.
/// The steps for virtual holds are in `HoldToolsModel+Virtual`.
@MainActor
@Observable
final class HoldToolsModel {
    enum Step: Equatable {
        case idle
        /// The first hold is picked; a tap picks the second.
        case pickingSecond(UUID)
        case merge(first: UUID, second: UUID, HoldMergePreview)
        /// The cut is drawn across the hold.
        case drawing(UUID, [NormalizedPoint])
        case split(UUID, [NormalizedPoint], HoldSplitPreview)
        /// The virtual hold is asked about; with `on`, it takes the place of that hold of the photo.
        case makingReal(UUID, on: UUID?)
        /// The first virtual hold is picked; a tap picks the one that is the same.
        case pickingVirtual(UUID)
        case joiningVirtual(first: UUID, second: UUID)
    }

    let source: HoldToolSource
    /// The wall the steps for virtual holds are sent to; a training photo has no such holds.
    let virtual: (wallId: UUID, client: APIClient)?
    var step = Step.idle
    /// The boulders picked to go to the smaller part of a split.
    var toSmaller: Set<UUID> = []
    /// Which part of a split the reader said keeps the links to the neighbouring photo; nil until they did.
    var linksToSmaller: Bool?
    /// The last merge or split, which Undo takes back.
    var last: HoldToolResult?
    var message: String?
    /// The hold left by a change to virtual holds, until the editor has picked it.
    var leftHoldId: UUID?
    private(set) var isBusy = false
    /// The last change's panel was closed; it stays undoable.
    private(set) var isPutAway = false

    /// Whether there is something to say or to answer over the photo.
    var showsPanel: Bool {
        step != .idle || message != nil || (last != nil && !isPutAway)
    }

    init(wallId: UUID, client: APIClient) {
        source = .wall(wallId, client)
        virtual = (wallId, client)
    }

    init(source: HoldToolSource) {
        self.source = source
        virtual = nil
    }

    /// Closes what is left over the photo once a change is made or refused.
    func putAway() {
        guard step == .idle, !isBusy else {
            return
        }
        message = nil
        isPutAway = true
    }

    func startMerge(_ first: UUID) {
        message = nil
        step = .pickingSecond(first)
    }

    func pickSecond(_ second: UUID) async {
        guard case .pickingSecond(let first) = step, first != second else {
            return
        }
        await run { self.step = .merge(first: first, second: second, try await self.source.previewMerge(first, second)) }
    }

    /// Merges the other hold into `kept` (the preview's suggestion unless picked otherwise).
    func merge(keeping kept: UUID) async -> Bool {
        guard case .merge(let first, let second, _) = step else {
            return false
        }
        let removed = kept == first ? second : first
        return await run {
            self.last = try await self.source.merge(kept, removed)
            self.message = HoldToolsText.merged(self.last!, boulders: self.source.hasBoulders)
            self.step = .idle
        }
    }

    func startSplit(_ holdId: UUID) {
        message = nil
        toSmaller = []
        linksToSmaller = nil
        step = .drawing(holdId, [])
    }

    func draw(_ point: NormalizedPoint) {
        guard case .drawing(let holdId, let stroke) = step else {
            return
        }
        step = .drawing(holdId, stroke + [point])
    }

    /// Drops what was drawn of the cut so far.
    func clearStroke() {
        if case .drawing(let holdId, _) = step {
            step = .drawing(holdId, [])
        }
    }

    func endStroke() async {
        guard case .drawing(let holdId, let stroke) = step, stroke.count >= 2 else {
            return
        }
        let cut = HoldToolsText.thinned(stroke)
        await run {
            let preview = try await self.source.previewSplit(holdId, cut)
            if let refusal = preview.refusal {
                // A cut that does not work: say why and let the cut be drawn again.
                self.message = refusal
                self.step = .drawing(holdId, [])
            } else {
                self.linksToSmaller = nil
                self.step = .split(holdId, cut, preview)
            }
        }
    }

    /// What the server does with the links unless told: they go with the part most of the hold's boulders are on.
    func serverLinksToSmaller(_ preview: HoldSplitPreview) -> Bool {
        let ticked = preview.boulders.count { toSmaller.contains($0.id) }
        return ticked > preview.boulders.count - ticked
    }

    func split() async -> Bool {
        guard case .split(let holdId, let stroke, let preview) = step, preview.refusal == nil else {
            return false
        }
        let request = HoldSplitRequest(
            stroke: stroke, bouldersOnSmallerPart: Array(toSmaller),
            panelLinksToSmaller: preview.panelLinks > 0 ? linksToSmaller : nil)
        return await run {
            self.last = try await self.source.split(holdId, request)
            self.message = HoldToolsText.split(self.last!, boulders: self.source.hasBoulders)
            self.step = .idle
        }
    }

    func undo() async -> Bool {
        guard let last else {
            return false
        }
        return await run {
            let undo = try await self.source.undo(last.batchId)
            let why = undo.error ?? "the holds changed since"
            self.message = undo.reverted ? "Undone." : "It could not be undone: \(why.hasSuffix(".") ? why : why + ".")"
            self.last = nil
        }
    }

    func cancel() {
        step = .idle
        toSmaller = []
        linksToSmaller = nil
    }

    @discardableResult
    func run(_ work: () async throws -> Void) async -> Bool {
        guard !isBusy else {
            return false
        }
        isBusy = true
        isPutAway = false
        defer { isBusy = false }
        do {
            try await work()
            return true
        } catch APIError.rejected(let refusal) {
            message = refusal
        } catch {
            message = source.unknownFailure
        }
        step = .idle
        return false
    }
}
