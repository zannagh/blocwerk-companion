import Foundation

/// The revise's "Hold to see original": the boulder as it was set, read once per source, to look at while picking on
/// today's wall.
extension BoulderEditorModel {
    /// Reads the boulder's older state on a revise, with the same guarded read as the boulder page's "Then". What was
    /// read for another source (`identity` is its cache identity) is dropped first. Nothing older, or a state that
    /// lands on no photo: no button. A cancelled or failed read (offline, an instance without the routes) leaves
    /// what there is.
    func loadReference(from service: (any GenerationReadService)?, identity: String?) async {
        forgetReference(unlessFrom: identity)
        guard case .revise(let boulderId) = mode, let service, reference == nil else {
            return
        }
        switch await BoulderOriginalRead.read(wallId: wallId, boulderId: boulderId, service: service) {
        case .original(let found):
            reference = found
        case .nothingOlder, .unshowable, .cancelled, .failed:
            return
        }
    }

    /// Drops what was read from another source. The page calls it as soon as its source changes, before any of its
    /// reads, so the other instance's photo is never offered while they run.
    func forgetReference(unlessFrom identity: String?) {
        if referenceIdentity != identity {
            reference = nil
            referenceIdentity = identity
        }
    }

    /// The old photo "Hold to see original" would show beside the picker's panel; nil without an older state or
    /// without a photo for it, and then there is no button.
    var referencePanel: WallPanel? {
        reference?.panel(beside: shownPanel ?? start ?? grid?.first)
    }
}
