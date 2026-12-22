import Foundation

/// One model per instance and wall for the app's lifetime: a page opened again while photos are sent shows that send,
/// instead of a second copy that could change or send the same photos.
@MainActor
enum PanelPhotosModels {
    private static var models: [String: PanelPhotosModel] = [:]

    static func model(partition: String, wallId: UUID) -> PanelPhotosModel {
        let key = "\(partition)/\(WallPaths.id(wallId))"
        if let known = models[key] {
            return known
        }
        let made = PanelPhotosModel(wallId: wallId)
        models[key] = made
        return made
    }

    /// `reader` signed out: a send still running for the instance stops, and their photos are deleted. All others
    /// stay, except photos without a list: nobody can be shown those, their owner neither.
    static func signOut(_ reader: PanelPhotoOwner?, of partition: String) {
        for key in models.keys.filter({ $0.hasPrefix(partition + "/") }) {
            models.removeValue(forKey: key)?.forget()
        }
        PanelPhotoStore.drafts(partition: partition, of: reader).forEach { $0.discard() }
        PanelPhotoStore.walls(partition: partition).filter { !$0.hasList }.forEach { $0.discard() }
    }
}
