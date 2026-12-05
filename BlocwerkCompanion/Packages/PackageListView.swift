import SwiftUI

struct PackageListView: View {
    @State private var packages: [CapturePackage] = []
    @State private var errorMessage: String?
    @State private var isLoading = true
    @State private var isRecovering = false

    @Environment(ScanUploadCenter.self) private var uploads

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
        .task { await refresh() }
        .refreshable { await refresh() }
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

    private func delete(_ offsets: IndexSet) {
        do {
            for index in offsets {
                // Photos are being copied into it for its upload: deleting now would leave half a package.
                if let scanId = packages[index].scanId, uploads.preparing.contains(scanId) {
                    errorMessage = "This scan is being prepared for its upload. Try again in a moment."
                    Task { await reload() }
                    return
                }
                try store.delete(packages[index])
                // Its upload goes too: there is nothing left to send.
                if let scanId = packages[index].scanId {
                    uploads.forget(scanId)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        packages.remove(atOffsets: offsets)
        Task { await reload() }
    }
}
