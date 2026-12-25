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
}
