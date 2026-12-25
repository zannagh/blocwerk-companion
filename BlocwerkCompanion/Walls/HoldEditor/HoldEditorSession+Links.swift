import Foundation

/// "Link holds across panels" in the editor's menu.
extension HoldEditorSession {
    /// Only a wall with a second photo has something to link to.
    static func offersLinks(photos: Int) -> Bool {
        photos > 1
    }

    /// Not over unsaved changes, nor under a merge or split.
    var mayLeaveForLinks: Bool {
        !model.hasChanges && !isToolBusy
    }

    /// Back from the links: a new one copies name, colour and more from one hold to the other, so the holds are read again,
    /// and the boulders with them. An edit begun meanwhile is left alone.
    func readAfterLinks() async {
        await model.load { mayLeaveForLinks && !model.history.isOpen && !model.isSaving }
    }
}
