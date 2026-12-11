import Foundation
import Observation

/// "Process this scan" for one scan: the package's photos with their panels and why it cannot start, then the start.
/// A server without the panel's route is said plainly, and the start then uses the package's own photos.
@MainActor
@Observable
final class ScanProcessModel {
    static let olderServerMessage = "This instance cannot list the scan's photos in the app yet. Starting uses the photos "
        + "and panels the scan was taken with."

    let wallId: UUID
    let scanId: UUID
    private(set) var info: ScanProcessInfo?
    var photos: [ScanProcessPhoto] = []
    /// The panel's route is missing: the start sends no photos.
    private(set) var isOlderServer = false
    private(set) var isLoading = true
    private(set) var isBusy = false
    private(set) var failure: String?

    init(wallId: UUID, scanId: UUID) {
        self.wallId = wallId
        self.scanId = scanId
    }

    var canStart: Bool {
        !isLoading && !isBusy && info?.blocked == nil && (isOlderServer || info != nil)
            && (isOlderServer || photos.contains(where: \.use))
    }

    func load(_ service: (any WallAdminService)?) async {
        defer { isLoading = false }
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            return
        }
        do {
            let info = try await service.scanProcessInfo(wallId, scanId: scanId)
            self.info = info
            photos = info.photos.map(ScanProcessPhoto.init)
        } catch WallAdminError.notAvailable {
            isOlderServer = true
        } catch {
            failure = WallScanListModel.text(error)
        }
    }

    /// Starts the processing; true when the instance took it.
    func start(_ service: (any WallAdminService)?) async -> Bool {
        guard canStart, let service else {
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            let chosen = isOlderServer ? nil : photos.filter(\.use).map(\.sent)
            try await service.startProcessing(wallId, scanId: scanId, photos: chosen)
            return true
        } catch {
            failure = WallScanListModel.text(error)
            return false
        }
    }
}
