import SwiftUI

/// Makes the file and opens the share sheet, for example for AirDrop to a Mac.
struct HoldScanShareButton: View {
    let item: HoldScanItem
    let content: HoldScanExport.Content

    @State private var shared: SharedFile?
    @State private var isPacking = false
    @State private var errorMessage: String?

    var body: some View {
        Button {
            pack()
        } label: {
            if isPacking {
                ProgressView()
            } else {
                Label(content == .model ? "Share the 3D model" : "Share the whole scan", systemImage: "square.and.arrow.up")
            }
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(isPacking)
        .sheet(item: $shared, onDismiss: removeCopy) { file in
            ActivityView(items: [file.url])
        }
        .alert("Could not share", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
        ) {
            Button("OK") {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func pack() {
        isPacking = true
        Task {
            do {
                shared = SharedFile(url: try await HoldScanExport.file(content, of: item))
            } catch {
                errorMessage = error.localizedDescription
            }
            isPacking = false
        }
    }

    /// Only a copy; the scan keeps its own files.
    private func removeCopy() {
        try? FileManager.default.removeItem(at: HoldScanExport.url(content, of: item))
    }
}
