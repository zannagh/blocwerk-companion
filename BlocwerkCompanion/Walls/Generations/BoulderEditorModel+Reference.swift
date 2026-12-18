import Foundation

/// The revise's "Hold to see original": the boulder as it was set, read once per source, to look at while picking on
/// today's wall.
extension BoulderEditorModel {
    /// Reads the boulder's older state on a revise, with the same guarded read as the boulder page's "Then". What was
    /// read for another source (`identity` is its cache identity) is dropped first. Nothing older, or a state that
    /// lands on no photo: no button. A cancelled or failed read (offline, an instance without the routes) leaves
    /// what there is.
    func loadReference(from service: (any GenerationReadService)?, identity: String?) async {
        if referenceIdentity != identity {
            reference = nil
            referenceIdentity = identity
        }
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
}
