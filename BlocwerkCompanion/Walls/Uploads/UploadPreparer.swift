import Foundation

/// Turns a picked photo or clip into an `UploadJob`: writes the multipart body to disk and gives the job its replay key.
enum UploadPreparer {
    static func photo(
        _ data: Data, wallId: UUID, instance: String, instanceHost: String = "", title: String = "Photo"
    ) throws -> UploadJob {
        let jpeg = try PhotoUploadPrep.prepare(data)
        return try job(
            target: .wallPhoto(wallId: wallId), instance: instance, instanceHost: instanceHost, title: title,
            parts: [.data(name: "file", fileName: "photo.jpg", contentType: "image/jpeg", bytes: jpeg)])
    }

    /// `file` stays where it is until the body has been copied; the caller removes it afterwards.
    static func clip(
        file: URL, contentType: String, thumbnail: Data?, wallId: UUID, boulderId: UUID, instance: String,
        instanceHost: String = "", title: String = "Beta video"
    ) throws -> UploadJob {
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize).flatMap { $0 }.map(Int64.init) ?? 0
        guard size > 0 else {
            throw UploadPrepareError.unreadable
        }
        guard size < UploadLimits.maxClipBytes else {
            throw UploadPrepareError.clipTooLarge
        }
        var parts: [MultipartPart] = [.file(name: "file", fileName: file.lastPathComponent, contentType: contentType, source: file)]
        if let thumbnail, thumbnail.count <= UploadLimits.maxThumbnailBytes {
            parts.append(.data(name: "thumbnail", fileName: "thumbnail.jpg", contentType: "image/jpeg", bytes: thumbnail))
        }
        parts.append(.data(name: "fileName", fileName: nil, contentType: nil, bytes: Data(file.lastPathComponent.utf8)))
        return try job(
            target: .betaVideo(wallId: wallId, boulderId: boulderId), instance: instance, instanceHost: instanceHost, title: title,
            parts: parts)
    }

    private static func job(
        target: UploadTarget, instance: String, instanceHost: String, title: String, parts: [MultipartPart]
    ) throws -> UploadJob {
        let boundary = MultipartBody.newBoundary()
        let bodyFile = UploadFiles.newBodyFile()
        let bytes: Int64
        do {
            bytes = try MultipartBody.write(parts, boundary: boundary, to: bodyFile)
        } catch {
            UploadFiles.remove(bodyFile)
            throw UploadPrepareError.unreadable
        }
        return UploadJob(
            id: UUID(), target: target, instance: instance, instanceHost: instanceHost, title: title, bodyFile: bodyFile, boundary: boundary,
            byteCount: bytes, createdAt: .now)
    }
}
