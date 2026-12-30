import Foundation

/// What a merge or split that is under way holds back, and what follows one.
extension HoldEditorSession {
    /// A merge or split is under way: the holds wait until it is done or cancelled.
    var isToolBusy: Bool {
        isToolWorking || tools.map { $0.step != .idle } ?? false
    }

    /// The instance is at a tool's call, or the holds are being read after one: nothing is changed or saved meanwhile,
    /// as the answer would take its place.
    var isToolWorking: Bool {
        isReadingChange || tools?.isBusy == true
    }

    /// The editor takes no finger: a save or a tool's call is under way, the holds were never read, or the photo that
    /// shows may be the one from before a crop.
    var isLocked: Bool {
        model.isSaving || isSayingRight || isToolWorking || isUnread || isPhotoOld
    }

    var isPhotoOld: Bool {
        croppedPanels?.isOld(model.panelId) ?? false
    }

    /// A tool waits for the reader's answer over the photo. A call or a read under way is not this: what shows stays.
    var isAnsweringTool: Bool {
        tools.map { $0.step != .idle } ?? false
    }

    /// Reads the holds again after a tool changed them. Of two joined holds the one that stays is picked, so that the
    /// editor does not report the other as gone.
    func toolMadeChange() async {
        if let left = tools?.leftHoldId {
            model.selectedId = left
            tools?.leftHoldId = nil
        } else if let last = tools?.last, last.otherHoldId == model.selectedId {
            model.selectedId = last.keptHoldId
        }
        isReadingChange = true
        defer { isReadingChange = false }
        await model.load { !model.hasChanges && !model.history.isOpen }
    }
}
