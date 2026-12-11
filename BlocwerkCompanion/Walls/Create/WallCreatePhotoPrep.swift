import Foundation

/// A picked or taken wall photo as the create page sends it: JPEG under the web's 10 MB, off the main thread.
enum WallCreatePhotoPrep {
    static func jpeg(from data: Data) async -> Result<Data, WallCreatePhotoProblem> {
        await Task.detached(priority: .userInitiated) {
            do {
                return .success(try PhotoUploadPrep.prepare(data, maxBytes: Int64(WallCreateModel.photoLimit)))
            } catch UploadPrepareError.photoTooLarge {
                return .failure(.tooLarge)
            } catch {
                return .failure(.unreadable)
            }
        }.value
    }
}
