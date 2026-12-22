import PhotosUI
import SwiftUI

/// "Add photo" for a wall's admins: pick a library photo, which is shrunk to what the instance takes and uploaded in
/// the background.
struct AddPhotoButton: View {
    let wallId: UUID

    @Environment(UploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var item: PhotosPickerItem?
    @State private var notice: String?

    var body: some View {
        if auth.mustAgreeToTerms {
            TermsRequiredButton(action: "add photos", compact: true)
        } else {
            picker
        }
    }

    private var picker: some View {
        PhotosPicker(selection: $item, matching: .images) {
            Label("Add photo", systemImage: "plus")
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
            guard let data = try await picked.loadTransferable(type: Data.self) else {
                throw UploadPrepareError.unreadable
            }
            let job = try UploadPreparer.photo(data, wallId: wallId, instance: WallCaches.partition(for: client.baseURL),
                instanceHost: client.baseURL.host() ?? "")
            await center.enqueue(job, client: client, reader: reader)
        } catch let error as UploadPrepareError {
            notice = error.message
        } catch {
            notice = UploadPrepareError.unreadable.message
        }
    }
}
