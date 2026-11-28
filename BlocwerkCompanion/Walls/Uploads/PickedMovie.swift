import CoreTransferable
import UniformTypeIdentifiers

/// A clip chosen in the photo library, copied to Application Support (the picker's own file goes away with the
/// picker).
struct PickedMovie: Transferable {
    let file: URL
    let contentType: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.file)
        } importing: { received in
            // The size is known before anything is copied: a clip the instance would refuse is not copied at all.
            let size = (try? received.file.resourceValues(forKeys: [.fileSizeKey]).fileSize).flatMap { $0 }.map(Int64.init) ?? 0
            guard size < UploadLimits.maxClipBytes else {
                throw UploadPrepareError.clipTooLarge
            }
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = UploadFiles.directory.appending(path: "\(UUID().uuidString.lowercased()).\(ext)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            UploadFiles.protect(copy)
            let mime = UTType(filenameExtension: ext)?.preferredMIMEType ?? "video/quicktime"
            return PickedMovie(file: copy, contentType: mime)
        }
    }
}
