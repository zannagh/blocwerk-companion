import AVFoundation

/// A clip copied without the metadata a phone writes into it (location, creation date and the like). A passthrough
/// export keeps the video and audio as they are and applies the system's sharing filter to the metadata, so it costs a
/// file copy, not a re-encode.
enum ClipSanitizer {
    struct Result {
        let file: URL
        let contentType: String
    }

    static func stripped(_ source: URL) async throws -> Result {
        let ext = source.pathExtension.lowercased()
        let isMP4 = ext == "mp4" || ext == "m4v"
        let type: AVFileType = isMP4 ? .mp4 : .mov
        let output = UploadFiles.directory.appending(path: "\(UUID().uuidString.lowercased()).\(isMP4 ? "mp4" : "mov")")
        guard let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetPassthrough) else {
            throw UploadPrepareError.metadataNotStripped
        }
        session.metadataItemFilter = AVMetadataItemFilter.forSharing()
        session.shouldOptimizeForNetworkUse = true
        do {
            try await session.export(to: output, as: type)
        } catch {
            UploadFiles.remove(output)
            throw UploadPrepareError.metadataNotStripped
        }
        UploadFiles.protect(output)
        return Result(file: output, contentType: isMP4 ? "video/mp4" : "video/quicktime")
    }
}
