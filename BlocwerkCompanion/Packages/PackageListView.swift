import SwiftUI

struct PackageListView: View {
    @State private var packages: [CapturePackage] = []
    @State private var errorMessage: String?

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
            if packages.isEmpty && errorMessage == nil {
                ContentUnavailableView("No captures yet", systemImage: "square.stack.3d.up.slash")
            }
        }
        .navigationTitle("Captures")
        .onAppear(perform: reload)
    }

    private func reload() {
        do {
            packages = try store.packages()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ offsets: IndexSet) {
        do {
            for index in offsets {
                try store.delete(packages[index])
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }
}
