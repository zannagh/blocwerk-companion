import Foundation

/// The reads that replace the wall editor's holds. Each locks the editor until it is over, however it ends, so that no
/// edit is made that the answer would take away.
extension HoldEditorSession {
    /// The panel was just opened: nothing is changed before its holds are there.
    @discardableResult
    func readFirst() -> Task<Void, Never> {
        locked { await self.model.load() }
    }

    /// The re-detect review closed, with something applied or not. An edit already made is left alone.
    @discardableResult
    func readAfterRedetect() -> Task<Void, Never> {
        let steps = model.history.steps
        return locked {
            await self.model.load {
                self.model.history.steps == steps && !self.model.hasChanges && !self.model.history.isOpen && !self.model.isSaving
            }
        }
    }

    /// After a crop this session is about the old photo: it is locked while `reopen` reads the wall and opens the panel
    /// anew. Where that did not work out, it can be edited again.
    @discardableResult
    func holdForReopen(_ reopen: @escaping () async -> Void) -> Task<Void, Never> {
        locked(reopen)
    }

    /// Locked from this moment on, not from when the task starts.
    private func locked(_ work: @escaping () async -> Void) -> Task<Void, Never> {
        isReadingChange = true
        return Task {
            defer { isReadingChange = false }
            await work()
        }
    }
}
