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
                PackageRow(package: package) { Task { await reload() } }
                    .bwListRow()
            }
            .onDelete(perform: delete)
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
        .confirmationDialog(
            auth.markReader.isKnown ? "Delete another account's scan?" : "Delete this scan?", isPresented: Binding(get: { asksToDelete != nil }, set: { if !$0 { asksToDelete = nil } }),
            titleVisibility: .visible, presenting: asksToDelete
        ) { package in
            Button("Delete from this device", role: .destructive) { delete(package) }
        } message: { package in
            Text(Self.question(package, record: package.scanId.flatMap(uploads.record)))
        }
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

    /// Never names the other account's wall: only whether the server has the scan.
    static func question(_ package: CapturePackage, record: ScanUploadRecord?) -> String {
        record?.status.isReceived == true
            ? "The server has received it and keeps its copy."
            : "It is not on the server yet. Deleted here, it is lost for the person who recorded it."
    }

    private func delete(_ offsets: IndexSet) {
        for package in offsets.map({ packages[$0] }) {
            let access = ScanAccess.of(
                package, record: package.scanId.flatMap(uploads.record), reader: auth.markReader,
                instance: auth.instance.map(WallCaches.partition(for:)))
            if access.isUsable {
                delete(package)
            } else {
                asksToDelete = package
                Task { await reload() }
            }
        }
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
