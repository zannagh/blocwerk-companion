import Foundation

/// One part of a multipart/form-data body.
enum MultipartPart: Sendable {
    /// A file copied in from disk (a clip is never held in memory).
    case file(name: String, fileName: String, contentType: String, source: URL)
    case data(name: String, fileName: String?, contentType: String?, bytes: Data)
}
