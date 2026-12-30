import SwiftUI

/// Before an upload starts: the wall it goes to, the wall's photos that go along (at least one), and whether mobile data
/// may be used. The wall and the instance are named on the button. Starting over keeps the wall: the instance holds the scan
/// for that wall until it removes the unfinished upload, and refuses it for another one.
struct ScanUploadSetup: View {
    let package: CapturePackage
    let scanId: UUID
    let client: APIClient
    /// Set when starting over: the wall the scan already went to.
    var fixedWall: WallSummary?
    /// Set when starting over: back to the upload as it was, without changing anything.
    var onBack: (() -> Void)?
    /// Set for the first scan of a wall just created: the wall is named as new, and the photos are asked per panel.
    var isNewWall = false

    @Environment(ScanUploadCenter.self) private var center
    @Environment(AuthStore.self) private var auth
    @Environment(\.scanAgain) private var scanAgain
    @State private var walls: [WallSummary] = []
    @State private var wallId: UUID?
    @State private var isLoading = true
    @State private var photos = ScanPhotoChoice()
    @State private var allowsCellular = false
    @State private var failure: String?

    private var isStarting: Bool { center.preparing.contains(scanId) }

    private var source: HTTPWallDataSource { HTTPWallDataSource(client: client) }
    private var wall: WallSummary? { walls.first { $0.id == wallId } }
    private var host: String { client.baseURL.host() ?? client.baseURL.absoluteString }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            if isStarting {
                ProgressView("Adding the photos to the scan...")
            }
            Text("\(package.byteCount.formatted(.byteCount(style: .file))) to \(host)")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let failure {
                BWNotice(text: failure, kind: .danger)
            }
            wallPicker
            if let wall {
                ScanUploadPhotos(wallId: wall.id, photos: photos, source: source, perPanel: isNewWall, onChanged: loadPhotos)
                    .disabled(isStarting)
            }
            ScanUploadOption(
                title: "Use mobile data",
                detail: "Off: the upload waits for Wi-Fi. A scan is several gigabytes.",
                isOn: $allowsCellular)
            Button(wall.map { "Upload to \($0.name)" } ?? "Choose a wall") { start() }
                .buttonStyle(.bwPrimary)
                .disabled(!photos.allowsUpload(wallChosen: wall != nil, isStarting: isStarting))
            if let onBack {
                Button("Back", action: onBack)
                    .buttonStyle(.bwSecondary)
                    .disabled(isStarting)
            }
        }
        .task { await loadWalls() }
        .onChange(of: wallId) { loadPhotos() }
    }

    @ViewBuilder
    private var wallPicker: some View {
        if let fixedWall, isNewWall {
            Text("To \(fixedWall.name), the wall you just created.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        } else if let fixedWall {
            Text("Again to \(fixedWall.name): a scan started on a wall can only go to that wall.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        } else if isLoading {
            ProgressView("Loading walls...")
        } else if walls.isEmpty {
            BWNotice(text: "No walls to upload to on \(host).", kind: .info)
        } else {
            Picker("Wall", selection: $wallId) {
                Text("Choose a wall").tag(UUID?.none)
                ForEach(walls) { wall in
                    Text(wall.name).tag(UUID?.some(wall.id))
                }
            }
            .pickerStyle(.menu)
        }
    }

    private func loadWalls() async {
        if let fixedWall {
            walls = [fixedWall]
            wallId = fixedWall.id
            isLoading = false
            return
        }
        do {
            walls = try await source.wallSummaries()
            wallId = ScanUploadWall.chosen(wallId, scanningAgain: scanAgain, scanStartedAt: package.startedAt, in: walls)
        } catch {
            failure = "The walls could not be read: \(error.localizedDescription)"
        }
        isLoading = false
    }

    private func loadPhotos() {
        let draft = wallId.map {
            ScanPhotoSource.of(PanelPhotoStore(partition: source.cacheIdentity, wallId: $0), reader: auth.panelPhotoOwner)
        }
        photos = ScanPhotoChoice(new: draft ?? [], inScan: ScanPhotoAdder.listedCount(in: package.url))
    }

    private func start() {
        guard let wall else {
            return
        }
        Task {
            do {
                try await center.prepareAndStart(
                    folder: package.url, scanId: scanId, wallId: wall.id, wallName: wall.name, allowsCellular: allowsCellular,
                    photos: photos.new, client: client, reader: auth.markReader)
            } catch {
                failure = "The upload could not start: \(error.localizedDescription)"
            }
        }
    }
}
