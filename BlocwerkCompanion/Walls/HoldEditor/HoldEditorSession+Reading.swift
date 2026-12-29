import Foundation

/// The reads that replace the wall editor's holds. Each locks the editor until it is over, however it ends, so that no
/// edit is made that the answer would take away.
extension HoldEditorSession {
    /// The holds were never read: the editor stays locked until they are.
    var isUnread: Bool {
        hasFailedFirstRead && !model.isLoaded
    }

    /// The panel was just opened, or is asked for again: nothing is changed before its holds are there.
    @discardableResult
    func readFirst() -> Task<Void, Never> {
        hasFailedFirstRead = false
        return locked {
            await self.model.load()
            self.hasFailedFirstRead = !self.model.isLoaded
        }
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

    /// After a crop this session is about the old photo: it is locked while the wall is read. The panel is then opened
    /// anew, unless this is no longer the session on screen (another photo was chosen meanwhile).
    @discardableResult
    func holdForReopen(
        isCurrent: @escaping () -> Bool, read: @escaping () async -> Void, open: @escaping () -> Void
    ) -> Task<Void, Never> {
        locked {
            await read()
            if isCurrent() {
                open()
            }
        }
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
