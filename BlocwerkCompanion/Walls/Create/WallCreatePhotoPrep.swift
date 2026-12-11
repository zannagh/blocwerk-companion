import Foundation

/// A picked or taken wall photo as the create page sends it: JPEG under the web's 10 MB, off the main thread.
enum WallCreatePhotoPrep {
    nonisolated static let limit = 10 * 1024 * 1024

    static func jpeg(from data: Data) async -> Result<Data, WallCreatePhotoProblem> {
        await Task.detached(priority: .userInitiated) {
            do {
                return .success(try PhotoUploadPrep.prepare(data, maxBytes: Int64(limit)))
            } catch UploadPrepareError.photoTooLarge {
                return .failure(.tooLarge)
            } catch {
                return .failure(.unreadable)
            }
        }.value
    }
}
