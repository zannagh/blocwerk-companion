import SwiftUI

struct PackageListView: View {
    @State private var packages: [CapturePackage] = []
    @State private var errorMessage: String?
    @State private var isLoading = true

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
                PackageRow(package: package)
                    .bwListRow()
            }
            .onDelete(perform: delete)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.bwBg)
        .bwTopBar()
        .task { await reload() }
        .refreshable { await reload() }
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
                try store.delete(packages[index])
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        packages.remove(atOffsets: offsets)
        Task { await reload() }
    }
}
