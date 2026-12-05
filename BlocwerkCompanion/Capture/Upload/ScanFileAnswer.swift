import Foundation

/// How the instance answered the `PUT` of one file.
struct ScanFileAnswer: Equatable, Sendable {
    var status: Int
    var body: Data
    var retryAfter: Int?

    var isStored: Bool {
        (200..<300).contains(status)
    }

    /// Nil when the file was stored, else why not.
    var error: ScanUploadError? {
        isStored ? nil : .answer(status: status, body: body, retryAfter: retryAfter)
    }
}
