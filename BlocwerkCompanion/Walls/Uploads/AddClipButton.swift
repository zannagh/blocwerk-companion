import PhotosUI
import SwiftUI

/// "Add video" for a wall's members: pick a clip from the library; it is copied, given a poster frame and uploaded in
/// the background (a clip over 1 GiB is refused here, before anything is sent).
struct AddClipButton: View {
    let wallId: UUID
    let boulderId: UUID

    @Environment(UploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @State private var item: PhotosPickerItem?
    @State private var notice: String?

    var body: some View {
        PhotosPicker(selection: $item, matching: .videos) {
            Label("Add video", systemImage: "plus")
        }
        .bwFont(.small)
        .foregroundStyle(.bwAccent)
        .disabled(instances.client == nil)
        .bwToast($notice)
        .onChange(of: item) { _, picked in
            guard let picked else {
                return
            }
            item = nil
            Task { await upload(picked) }
        }
    }

    private func upload(_ picked: PhotosPickerItem) async {
        guard let client = instances.client else {
            return
        }
        do {
            guard let movie = try await picked.loadTransferable(type: PickedMovie.self) else {
                throw UploadPrepareError.unreadable
            }
            defer { UploadFiles.remove(movie.file) }
            let poster = await ThumbnailMaker.poster(for: movie.file)
            let job = try UploadPreparer.clip(
                file: movie.file, contentType: movie.contentType, thumbnail: poster, wallId: wallId, boulderId: boulderId,
                instance: WallCaches.partition(for: client.baseURL))
            await center.enqueue(job, client: client)
        } catch let error as UploadPrepareError {
            notice = error.message
        } catch {
            notice = UploadPrepareError.unreadable.message
        }
    }
}
