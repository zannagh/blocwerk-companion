import Foundation

/// Why a scan upload stopped or paused. `isRetryable` errors are tried again by themselves after a wait; the others
/// stop the upload and show the instance's sentence.
enum ScanUploadError: Error, Equatable, Sendable {
    /// No connection, a dropped one or a time-out.
    case offline
    /// 408, 429 or 5xx: the instance was busy or failed; `retryAfter` in seconds when it said.
    case busy(status: Int, retryAfter: Int?)
    /// 401: the key no longer works. Sign in again, then the upload goes on from the same file.
    case signedOut
    /// 426: the instance no longer serves this app's version. The upload waits for the updated app.
    case appTooOld
    /// 403, 404, 409, 410, 413, 422 and other refusals, with the instance's sentence.
    case refused(status: Int, message: String, problems: [String])
    /// The package on this iPhone cannot be sent as it is (no readable manifest, a file missing).
    case package(String)
    /// The instance answered something that is not a scan state, or redirected to another origin.
    case unexpectedAnswer
    /// The secure connection failed: the instance's certificate is not trusted (or the clock is wrong). Not tried again.
    case insecure

    var isRetryable: Bool {
        switch self {
        case .offline, .busy:
            true
        default:
            false
        }
    }

    /// One sentence for the screen.
    var message: String {
        switch self {
        case .offline:
            "No connection to the instance. The upload goes on when there is one."
        case .busy(let status, _):
            "The instance is busy (\(status)). Trying again shortly."
        case .appTooOld:
            "Update the app to go on with this upload."
        case .signedOut:
            "This device was signed out. Sign in again to go on with the upload."
        case .refused(_, let message, _):
            message
        case .package(let message):
            message
        case .unexpectedAnswer:
            "The instance gave an answer this app does not understand."
        case .insecure:
            "The secure connection to the instance failed: its certificate is not trusted. Check the date on this device or ask the instance's admin."
        }
    }

    /// The error for an answer that is not a 2xx.
    static func answer(status: Int, body: Data, retryAfter: Int?) -> ScanUploadError {
        UpdateRequiredSignal.observe(status: status, body: body)
        switch status {
        case 401:
            return .signedOut
        case UpdateRequiredSignal.status:
            return UpdateRequiredSignal.isUpdateRequired(status: status, body: body)
                ? .appTooOld : .busy(status: status, retryAfter: retryAfter)
        case 408, 429, 500...599:
            return .busy(status: status, retryAfter: retryAfter)
        case 410:
            return .refused(status: 410, message: goneMessage, problems: [])
        default:
            let refusal = ScanRefusal.read(body)
            let message = refusal?.message?.trimmingCharacters(in: .whitespacesAndNewlines)
            return .refused(
                status: status, message: message?.isEmpty == false ? message! : "The instance refused the upload (\(status)).",
                problems: refusal?.problems ?? [])
        }
    }

    /// 410: the instance removed this scan's uploaded files (after its retention time), so it cannot take them again.
    static let goneMessage = "The server has removed this scan's files. Start a new scan of the wall to upload it again."

    /// The error for a request that got no answer: a network error is `offline`; any other error (a key that cannot
    /// be read, say) passes through as it is, so it is neither shown as "no connection" nor tried again.
    static func transport(_ error: any Error) -> any Error {
        if let error = error as? ScanUploadError {
            return error
        }
        guard let error = error as? URLError else {
            return error
        }
        return Self.certificateErrors.contains(error.code) ? ScanUploadError.insecure : ScanUploadError.offline
    }

    private static let certificateErrors: Set<URLError.Code> = [
        .secureConnectionFailed, .serverCertificateHasBadDate, .serverCertificateUntrusted,
        .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid, .clientCertificateRejected,
        .clientCertificateRequired, .appTransportSecurityRequiresSecureConnection,
    ]
}
