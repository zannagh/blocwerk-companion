import SwiftUI

/// Zips a package and opens the share sheet (AirDrop, Files, …). A plain button rather than a
/// ShareLink: the zip is made on demand, and ShareLink can fail to present inside a Form.
struct SharePackageButton: View {
    let package: URL

    @State private var shared: SharedFile?
    @State private var isPreparing = false
    @State private var errorMessage: String?

    var body: some View {
        Button {
            prepare()
        } label: {
            if isPreparing {
                ProgressView()
            } else {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
        .disabled(isPreparing)
        .sheet(item: $shared, onDismiss: removeArchive) { file in
            ActivityView(items: [file.url])
        }
        .alert("Could not export", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func prepare() {
        isPreparing = true
        Task {
            do {
                shared = SharedFile(url: try await PackageArchiver.zip(package))
            } catch {
                errorMessage = error.localizedDescription
            }
            isPreparing = false
        }
    }

    private func removeArchive() {
        let archive = URL.temporaryDirectory.appending(path: package.lastPathComponent + ".zip")
        try? FileManager.default.removeItem(at: archive)
    }
}
