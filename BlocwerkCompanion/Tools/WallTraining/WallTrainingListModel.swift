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
    private(set) var isReadingNotice = false
    private var hasAsked = false

    init(service: any WallTrainingService) {
        self.service = service
    }

    var canUpload: Bool {
        overview?.enabled == true && notice == nil && !isUploading
    }

    /// The notice still to read; only for an account that may add photos.
    var notice: TrainingNotice? {
        overview?.enabled == true ? overview?.notice : nil
    }

    /// True the first time of this visit that there is a notice to read, so that "Not now" lasts until the tool is
    /// opened anew.
    func asksForNotice() -> Bool {
        guard !hasAsked, notice != nil else {
            return false
        }
        hasAsked = true
        return true
    }

    /// Stores that the notice in the shown `version` was read; true once it is, also where only the answer was lost. A
    /// refusal (the text changed meanwhile) reads the new one.
    func readNotice(version: Int) async -> Bool {
        guard version == notice?.version, !isReadingNotice else {
            return false
        }
        isReadingNotice = true
        failure = nil
        defer { isReadingNotice = false }
        do {
            try await service.readNotice(version: version)
            overview?.notice = nil
            await load()
            return true
        } catch {
            let refusal = TrainingText.message(for: error)
            await load()
            guard overview?.notice != nil else {
                return true
            }
            failure = refusal
            return false
        }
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

    /// Reads the picked photo (`load`), makes it a JPEG within `TrainingPhoto.maxPixels` off the main actor, and uploads
    /// it. Busy from the start, so a second pick while the first is read cannot start a second upload. A photo that cannot
    /// be read or turned into a JPEG says so instead.
    func uploadPicked(_ load: @Sendable () async throws -> Data?) async -> UUID? {
        guard canUpload else {
            return nil
        }
        isUploading = true
        failure = nil
        defer { isUploading = false }
        guard let data = try? await load(),
              let jpeg = await Task.detached(priority: .userInitiated, operation: { TrainingPhoto.jpeg(from: data) }).value
        else {
            failure = TrainingText.unreadablePhoto
            return nil
        }
        return await send(jpeg)
    }

    /// Uploads the photo and reads the list again; answers the new project, or nil after a refusal (shown).
    func upload(_ jpeg: Data) async -> UUID? {
        guard canUpload else {
            return nil
        }
        isUploading = true
        failure = nil
        defer { isUploading = false }
        return await send(jpeg)
    }

    private func send(_ jpeg: Data) async -> UUID? {
        do {
            let id = try await service.upload(jpeg)
            await load()
            return id
        } catch {
            let refusal = TrainingText.message(for: error)
            // A newer notice unread refuses the photo, in words that send to the website: read it and ask here.
            await load()
            failure = notice == nil ? refusal : TrainingText.noticeChanged
            return nil
        }
    }
}
