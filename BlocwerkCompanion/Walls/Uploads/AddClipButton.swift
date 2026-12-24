import PhotosUI
import SwiftUI

/// "Add video" for who may add one: pick a clip from the library; it is copied, given a poster frame and uploaded in
/// the background (a clip over 1 GiB is refused here, before anything is sent).
struct AddClipButton: View {
    let place: BoulderPlace
    let boulderId: UUID

    @Environment(UploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var item: PhotosPickerItem?
    @State private var notice: String?

    var body: some View {
        if auth.mustAgreeToTerms {
            TermsRequiredButton(action: "add videos", compact: true)
        } else {
            picker
        }
    }

    private var picker: some View {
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
        // Now: who is signed in may change while the file is made ready.
        let reader = auth.markReader
        do {
            guard let movie = try await picked.loadTransferable(type: PickedMovie.self) else {
                throw UploadPrepareError.unreadable
            }
            defer { UploadFiles.remove(movie.file) }
            // The clip goes up without the location and dates the phone wrote into it.
            let clean = try await ClipSanitizer.stripped(movie.file)
            defer { UploadFiles.remove(clean.file) }
            let poster = await ThumbnailMaker.poster(for: clean.file)
            let job = try UploadPreparer.clip(
                file: clean.file, contentType: clean.contentType, thumbnail: poster, place: place, boulderId: boulderId,
                instance: WallCaches.partition(for: client.baseURL), instanceHost: client.baseURL.host() ?? "")
            await center.enqueue(job, client: client, reader: reader)
        } catch let error as UploadPrepareError {
            notice = error.message
        } catch {
            notice = UploadPrepareError.unreadable.message
        }
    }
}
