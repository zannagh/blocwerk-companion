import SwiftUI

/// Exports a package as one .bwscan file and opens the share sheet (AirDrop, Files, …). A plain button rather than a
/// ShareLink: the zip is made on demand, and ShareLink can fail to present inside a Form.
struct SharePackageButton: View {
    let package: URL
    var title = "Share"
    /// Prepares the export as soon as the button appears (mock scan screenshots).
    var opensImmediately = false

    @State private var shared: SharedFile?
    @State private var isPreparing = false
    @State private var errorMessage: String?
    @State private var export: Task<Void, Never>?

    var body: some View {
        Button {
            prepare()
        } label: {
            if isPreparing {
                ProgressView()
            } else {
                Label(title, systemImage: "square.and.arrow.up")
            }
        }
        .disabled(isPreparing)
        .task {
            if opensImmediately {
                prepare()
            }
        }
        .onDisappear {
            // A half-written archive is removed by the archiver when it is cancelled.
            export?.cancel()
        }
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
        export = Task {
            do {
                shared = SharedFile(url: try await PackageArchiver.archive(package))
            } catch is CancellationError {
                // The view went away.
            } catch {
                errorMessage = error.localizedDescription
            }
            isPreparing = false
        }
    }

    private func removeArchive() {
        try? FileManager.default.removeItem(at: PackageArchiver.archiveURL(for: package))
    }
}
