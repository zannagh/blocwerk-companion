import Foundation

/// A panel update without a server (debug screenshots and tests): the steps in memory, as the instance takes them.
actor StubPanelUpdateService: PanelUpdateService {
    private(set) var current: PanelUpdateRun
    private(set) var uploads: [String] = []
    private(set) var started: PanelStartRequest?
    private let cells: [PanelCell]
    private let sortsInstantly: Bool

    init(cells: [PanelCell], run: PanelUpdateRun? = nil, sortsInstantly: Bool = true) {
        self.cells = cells
        self.sortsInstantly = sortsInstantly
        current = run ?? PanelUpdateRun(id: UUID(), status: PanelUpdateRun.uploading, photos: [], videos: [], picks: [])
    }

    func begin(_ wallId: UUID) async throws -> PanelUpdateRun {
        if await DebugLaunch.failsThisPanelSend() {
            throw PanelUpdateError.offline
        }
        return current
    }

    func run(_ wallId: UUID, runId: UUID) async throws -> PanelUpdateRun {
        // The sample page asks a new stub, which has not seen the photos it was sent.
        if DebugLaunch.updateFails, current.status == PanelUpdateRun.uploading {
            return PanelUpdateRun(
                id: runId, status: PanelUpdateRun.failed, photos: [], videos: [], picks: [], error: DebugLaunch.updateFailure,
                fullRevision: DebugLaunch.failedStartOver)
        }
        return current
    }

    func upload(runId: UUID, name: String, jpeg: Data) async throws -> PanelFileAnswer {
        let photo = PanelRunPhoto(photoId: UUID(), fileName: name)
        uploads.append(name)
        current.photos.append(photo)
        return PanelFileAnswer(photoId: photo.photoId)
    }

    func sort(_ wallId: UUID, runId: UUID) async throws {
        current.status = PanelUpdateRun.sorting
        if sortsInstantly {
            finishSorting()
        }
    }

    func finishSorting() {
        current.status = PanelUpdateRun.readyToStart
        // The instance's own pick, which the reader's choices replace.
        current.picks = cells.map { PanelChoice(col: $0.col, row: $0.row, photoId: current.photos.first?.photoId) }
    }

    func start(_ wallId: UUID, runId: UUID, _ request: PanelStartRequest) async throws {
        started = request
        current.status = 3
        current.picks = request.choices
        current.fullRevision = request.fullRevision
        if DebugLaunch.updateFails {
            DebugLaunch.failedStartOver = request.fullRevision ?? false
        }
    }
}
