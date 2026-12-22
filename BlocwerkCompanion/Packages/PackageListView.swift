import SwiftUI

struct PackageListView: View {
    @State private var packages: [CapturePackage] = []
    @State private var errorMessage: String?
    @State private var isLoading = true
    @State private var isRecovering = false
    /// Another account's scan the reader swiped away: asked about first.
    @State private var asksToDelete: CapturePackage?

    @Environment(ScanUploadCenter.self) private var uploads
    @Environment(AuthStore.self) private var auth

    private let store = PackageStore()

    var body: some View {
        // A list, for swipe to delete, styled as the web app's rows.
        List {
            Group {
                BWBackTitle(title: "Saved scans")
                    .padding(.top, BWSpace.l)
                    .padding(.bottom, BWSpace.m)
                if let errorMessage {
                    BWNotice(text: errorMessage, kind: .danger)
                }
                status
            }
            .bwListRow()
            ForEach(packages) { package in
                row(package)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.bwBg)
        .bwTopBar()
        .task {
            await refresh()
            if DebugLaunch.scanSample == "question" {
                asksToDelete = packages.first { $0.name == "sample-other" }
            }
        }
        .refreshable { await refresh() }
    }

    /// Another account's scan is asked about first, at its row: the row stays while the question is open.
    private func row(_ package: CapturePackage) -> some View {
        PackageRow(package: package) { Task { await reload() } }
            .confirmationDialog(
                access(package) == .someoneElses ? "Delete another account's scan?" : "Delete this scan?",
                isPresented: Binding(get: { asksToDelete?.id == package.id }, set: { if !$0 { asksToDelete = nil } }),
                titleVisibility: .visible
            ) {
                Button("Delete from this device", role: .destructive) { delete(package) }
            } message: {
                Text(Self.question(package, record: package.scanId.flatMap(uploads.record)))
            }
            .bwListRow()
            .swipeActions {
                if access(package).isUsable {
                    Button("Delete", role: .destructive) { delete(package) }
                } else {
                    Button("Delete") { asksToDelete = package }
                        .tint(.red)
                }
            }
    }

    private func access(_ package: CapturePackage) -> ScanAccess {
        .of(package, record: package.scanId.flatMap(uploads.record), reader: auth.markReader,
            instance: auth.instance.map(WallCaches.partition(for:)))
    }

    @ViewBuilder
    private var status: some View {
        if packages.isEmpty && isLoading {
            ProgressView("Loading...")
                .frame(maxWidth: .infinity)
                .padding(48)
        } else if packages.isEmpty && errorMessage == nil {
            BWEmptyState(message: "No captures yet. Recordings from Tools > Wall scan show up here.")
        }
    }

    /// Lists the packages, then finalises interrupted recordings off the main actor and lists
    /// again if any was.
    private func refresh() async {
        await reload()
        guard !isRecovering else {
            return
        }
        isRecovering = true
        defer { isRecovering = false }
        let recovered = await PackageRecovery(root: store.root).recoverAll()
        if !recovered.isEmpty {
            await reload()
        }
    }

    private func reload() async {
        do {
            packages = try await store.load()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    /// Names the scan as its row does, never the other account's wall, and says whether the server has it.
    nonisolated static func question(_ package: CapturePackage, record: ScanUploadRecord?) -> String {
        let scan = "The scan \(package.startedAt.map { "of \($0.formatted(.dateTime))" } ?? package.name)"
        return record?.status.isReceived == true
            ? "\(scan) is on the server, which keeps its copy."
            : "\(scan) is not on the server yet. Deleted here, it is lost for the person who recorded it."
    }

    private func delete(_ package: CapturePackage) {
        // Photos are being copied into it for its upload: deleting now would leave half a package.
        if let scanId = package.scanId, uploads.preparing.contains(scanId) {
            errorMessage = "This scan is being prepared for its upload. Try again in a moment."
            Task { await reload() }
            return
        }
        do {
            try store.delete(package)
            // Its upload goes too: there is nothing left to send.
            if let scanId = package.scanId {
                uploads.forget(scanId)
            }
            packages.removeAll { $0.id == package.id }
        } catch {
            errorMessage = error.localizedDescription
        }
        Task { await reload() }
    }
}
