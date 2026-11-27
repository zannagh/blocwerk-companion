import SwiftUI

struct PackageListView: View {
    @State private var packages: [CapturePackage] = []
    @State private var errorMessage: String?
    @State private var isLoading = true

    private let store = PackageStore()

    var body: some View {
        List {
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
            ForEach(packages) { package in
                PackageRow(package: package)
            }
            .onDelete(perform: delete)
        }
        .overlay {
            if packages.isEmpty && isLoading {
                ProgressView()
            } else if packages.isEmpty && errorMessage == nil {
                ContentUnavailableView("No captures yet", systemImage: "square.stack.3d.up.slash")
            }
        }
        .navigationTitle("Captures")
        .task { await reload() }
    }

    private func reload() async {
        do {
            packages = try await store.load()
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
