import Foundation

/// What is left to send, from the instance's answer to a begin: the missing files, split into the large lane (video
/// pieces, the mesh, large raw streams) and the small one (depth and confidence maps, photos, small streams).
struct ScanUploadPlan: Equatable, Sendable {
    var large: [ScanUploadFile]
    var small: [ScanUploadFile]
    /// What the instance already holds.
    var receivedBytes: Int64
    var totalBytes: Int64
    /// Set when the instance takes packs of small files: how large one may be.
    var maxPackBytes: Int64?

    var isEmpty: Bool {
        large.isEmpty && small.isEmpty
    }

    var bytesLeft: Int64 {
        (large + small).reduce(0) { $0 + $1.bytes }
    }

    /// The plan for `state`. A name the instance asks for that the package does not list means the two disagree
    /// about the manifest: the upload stops rather than guess.
    init(state: ScanServerState, package: ScanUploadPackage) throws {
        var large: [ScanUploadFile] = []
        var small: [ScanUploadFile] = []
        for name in state.missing {
            guard let file = package.files[name] else {
                throw ScanUploadError.package("The instance asks for \(name), which this scan does not have.")
            }
            if file.isLarge {
                large.append(file)
            } else {
                small.append(file)
            }
        }
        // The largest first: a long piece starts early and the end of the upload is not one lone video.
        self.large = large.sorted { $0.bytes > $1.bytes }
        self.small = small
        receivedBytes = state.receivedBytes
        totalBytes = state.totalBytes
        maxPackBytes = state.maxPackBytes
    }
}
