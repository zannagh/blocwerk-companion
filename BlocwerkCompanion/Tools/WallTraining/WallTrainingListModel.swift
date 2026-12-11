import Foundation
import Observation

/// The Wall Training list, as the web's page: whether the account sees it, may upload, its quota and projects. A photo
/// from the library is sent as JPEG (which also drops its metadata); the new project opens after it.
@MainActor
@Observable
final class WallTrainingListModel {
    private let service: any WallTrainingService
    private(set) var overview: TrainingOverview?
    private(set) var isUploading = false
    private(set) var failure: String?

    init(service: any WallTrainingService) {
        self.service = service
    }

    var canUpload: Bool {
        overview?.enabled == true && !isUploading
    }

    /// Reads the overview; an instance without the routes shows the card nowhere, as for an account that does not see it.
    func load() async {
        do {
            overview = try await service.overview()
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            overview = overview ?? .hidden
            failure = TrainingText.message(for: error)
        }
    }

    /// Reads the picked photo (`load`), makes it a JPEG within `TrainingPhoto.maxPixels` and uploads it. A photo that
    /// cannot be read or turned into a JPEG says so instead.
    func uploadPicked(_ load: @Sendable () async throws -> Data?) async -> UUID? {
        guard canUpload else {
            return nil
        }
        guard let data = try? await load(), let jpeg = TrainingPhoto.jpeg(from: data) else {
            failure = TrainingText.unreadablePhoto
            return nil
        }
        return await upload(jpeg)
    }

    /// Uploads the photo and reads the list again; answers the new project, or nil after a refusal (shown).
    func upload(_ jpeg: Data) async -> UUID? {
        guard canUpload else {
            return nil
        }
        isUploading = true
        failure = nil
        defer { isUploading = false }
        do {
            let id = try await service.upload(jpeg)
            await load()
            return id
        } catch {
            failure = TrainingText.message(for: error)
            return nil
        }
    }
}
