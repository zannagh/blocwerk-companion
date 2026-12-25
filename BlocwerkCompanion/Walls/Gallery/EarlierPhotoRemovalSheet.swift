import SwiftUI

/// The question before an earlier photo is removed, over the gallery's lightbox: the same one the wall settings ask.
struct EarlierPhotoRemovalSheet: ViewModifier {
    let model: EarlierPhotosModel?
    /// The photo that was open when it was asked: the question calls it as the lightbox does. The list can have the same
    /// picture under another place or day.
    let opened: GalleryDocumentImage?
    let onRemoved: ((EarlierPhoto) -> Void)?

    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallDataSource) private var source

    func body(content: Content) -> some View {
        content.sheet(item: Binding(get: { model?.asked }, set: { if $0 == nil { model?.dismiss() } })) { photo in
            if let model {
                EarlierPhotoQuestion(wallId: model.wallId, photo: photo, model: model, title: opened?.titleAndDate) {
                    Task { await remove(photo, model) }
                }
            }
        }
    }

    private func remove(_ photo: EarlierPhoto, _ model: EarlierPhotosModel) async {
        await model.remove(with: EarlierPhotoServices.current(instances: instances)) {
            // First, so the removed photo does not stand there while the reads below run.
            onRemoved?(photo)
            // Reading the wall again drops this iPhone's copies of the photos it names as removed.
            _ = try? await source?.wall(model.wallId)
        }
    }
}
