import Foundation

/// Sends a draft's photos and starts the update with the reader's answers. Every step can be repeated: what the
/// instance already has is found again and not sent twice.
struct PanelUpdateSender: Sendable {
    let service: any PanelUpdateService
    let store: PanelPhotoStore
    var pollDelay = Duration.seconds(2)
    var polls = 60

    /// `progress` gets how many photos are sent; `changed` gets the draft after each step, to be kept on disk.
    /// `startingOver`: the wall was fully reset, nothing old is carried over.
    func send(
        _ draft: PanelPhotoDraft,
        startingOver: Bool = false,
        progress: @MainActor (Int) -> Void,
        changed: @MainActor (PanelPhotoDraft) throws -> Void
    ) async throws {
        var draft = draft
        var run = try await ownRun(&draft)
        try await changed(draft)
        if run.status == PanelUpdateRun.uploading {
            try await upload(&draft, to: run, progress: progress, changed: changed)
            try await service.sort(draft.wallId, runId: run.id)
            run = try await service.run(draft.wallId, runId: run.id)
        } else {
            guard adopt(run, into: &draft) else {
                throw PanelUpdateError.alreadyUsed
            }
        }
        run = try await waitForSort(run, wallId: draft.wallId)
        let choices = try choices(for: draft, run: run)
        if run.status == PanelUpdateRun.readyToStart {
            try await service.start(draft.wallId, runId: run.id, PanelStartRequest(choices: choices, fullRevision: startingOver))
        } else if run.status >= PanelUpdateRun.failed || Set(choices) != Set(run.picks) {
            // Started before, but not with these answers.
            throw run.error.map { PanelUpdateError.refused(UpdateReason.plain($0)) } ?? PanelUpdateError.alreadyUsed
        } else if run.fullRevision ?? false != startingOver {
            throw PanelUpdateError.startedOtherwise
        }
    }

    /// The open run when it is this draft's, or one nobody has used yet. Never somebody else's photos.
    private func ownRun(_ draft: inout PanelPhotoDraft) async throws -> PanelUpdateRun {
        let run = try await service.begin(draft.wallId)
        if run.id == draft.runId {
            return run
        }
        guard run.isFresh else {
            throw PanelUpdateError.otherUpdate
        }
        draft.runId = run.id
        for index in draft.answers.indices {
            draft.answers[index].photoId = nil
        }
        return run
    }

    private func upload(
        _ draft: inout PanelPhotoDraft, to run: PanelUpdateRun,
        progress: @MainActor (Int) -> Void, changed: @MainActor (PanelPhotoDraft) throws -> Void
    ) async throws {
        _ = adopt(run, into: &draft)
        for index in draft.answers.indices {
            await progress(index)
            guard draft.answers[index].photoId == nil else {
                continue
            }
            let answer = draft.answers[index]
            guard let jpeg = try? Data(contentsOf: store.url(answer.file)) else {
                throw PanelUpdateError.refused("The photo of the \(answer.cell.nameInSentence) is gone. Take it again.")
            }
            let sent = try await service.upload(runId: run.id, name: answer.file, jpeg: jpeg)
            guard let photoId = sent.photoId else {
                throw PanelUpdateError.refused("\(answer.cell.name): \(sent.problem ?? "the photo was not taken.")")
            }
            draft.answers[index].photoId = photoId
            try await changed(draft)
        }
        await progress(draft.answers.count)
    }

    /// Takes over the ids of photos the instance already has, by their names; true when it has them all.
    private func adopt(_ run: PanelUpdateRun, into draft: inout PanelPhotoDraft) -> Bool {
        for index in draft.answers.indices {
            draft.answers[index].photoId = run.photos.first { $0.fileName == draft.answers[index].file }?.photoId
        }
        return draft.answers.allSatisfy { $0.photoId != nil }
    }

    private func waitForSort(_ run: PanelUpdateRun, wallId: UUID) async throws -> PanelUpdateRun {
        var run = run
        for _ in 0..<polls where run.status <= PanelUpdateRun.sorting {
            try await Task.sleep(for: pollDelay)
            run = try await service.run(wallId, runId: run.id)
        }
        guard run.status > PanelUpdateRun.sorting else {
            throw PanelUpdateError.stillSorting
        }
        return run
    }

    /// One choice for every panel of the run: the reader's photo, or "keep the old one".
    private func choices(for draft: PanelPhotoDraft, run: PanelUpdateRun) throws -> [PanelChoice] {
        let cells = Set(run.picks.map(\.cell))
        guard draft.answers.allSatisfy({ cells.contains($0.cell) }) else {
            throw PanelUpdateError.wallChanged
        }
        return cells.sorted().map {
            PanelChoice(col: $0.col, row: $0.row, photoId: draft.answer(for: $0)?.photoId)
        }
    }
}
