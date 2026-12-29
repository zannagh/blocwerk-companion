import Foundation

/// The sentence an upload's answer is shown as, and whether a retry can ever work.
enum UploadError {
    static func state(
        status: Int, body: Data?, retryAfter: Int? = nil, isVideo: Bool, isInGym: Bool = false
    ) -> UploadState {
        let refusal = body.flatMap { try? JSONDecoder().decode(UploadRefusal.self, from: $0) }
        UpdateRequiredSignal.observe(status: status, body: body)
        switch status {
        case UpdateRequiredSignal.status where UpdateRequiredSignal.isUpdateRequired(status: status, body: body):
            return .failed(message: "Update the app, then try again. Your file is kept.", permanent: false)
        case 401:
            return .failed(message: "You were signed out. Sign in and try again; the file is kept.", permanent: false)
        case 403 where refusal?.code == TermsRefusal.code:
            return needsTerms
        case 403 where isInGym:
            return .failed(message: "You can't add videos here.", permanent: true)
        case 403:
            return .failed(message: isVideo ? "Only wall members can add beta videos." : "Only the wall's admins can add photos.", permanent: true)
        case 404:
            let what = isInGym ? "This boulder" : "This wall or boulder"
            return .failed(message: "\(what) is not available to you.", permanent: true)
        case 409:
            return conflict(refusal)
        case 411:
            return .failed(message: "The clip could not be sent with its length. Try again.", permanent: false)
        case 413:
            return .failed(message: isVideo ? "This clip is over 1 GiB. Trim or compress it and add it again." : "This photo is over 20 MB.", permanent: true)
        case 415:
            return .failed(message: isVideo ? "That file is not a video the instance accepts." : "Only JPEG, PNG or WebP photos can be added.", permanent: true)
        case 429:
            let wait = retryAfter.map { "Try again in \($0) seconds." } ?? "Try again in a moment."
            return .failed(message: "Too many uploads. \(wait)", permanent: false)
        case 400:
            return .failed(message: refusal?.message ?? "The instance refused this upload.", permanent: true)
        default:
            return .failed(message: "The upload did not go through. Check your connection and try again.", permanent: refusal?.permanent ?? false)
        }
    }

    /// The account has not agreed to the community rules: not permanent, the file is kept and Try again works once it has.
    static let needsTerms = UploadState.failed(
        message: "Agree to the community rules to add this. Your file is kept; then try again.", permanent: false)

    /// 409 is two things: the quota (permanent: only time or a deleted clip frees space; the message says how much
    /// is used) and a retry that arrived while the first request is still running (not permanent).
    private static func conflict(_ refusal: UploadRefusal?) -> UploadState {
        if refusal?.permanent == true {
            return .failed(message: refusal?.message ?? "Your beta video quota is used up for now.", permanent: true)
        }
        return .failed(message: "This upload is still being received. Try again in a few minutes.", permanent: false)
    }

    /// An answer from another address than the request's: a redirect the system followed on its own. The upload is
    /// not taken as stored.
    static let redirected = UploadState.failed(
        message: "The instance answered from a different address, so this upload was not accepted.", permanent: true)

    static let sentByOlderApp = UploadState.failed(
        message: "The app was updated while this was sending. Try again.", permanent: false)

    static func transportFailure(isCancellation: Bool) -> UploadState {
        isCancellation
            ? .failed(message: "Cancelled.", permanent: true)
            : .failed(message: "The upload did not go through. Check your connection and try again.", permanent: false)
    }

    static func message(for error: any Error) -> UploadState {
        if let url = error as? URLError, url.code == .cancelled {
            return .failed(message: "Cancelled.", permanent: true)
        }
        return .failed(message: "The upload did not go through. Check your connection and try again.", permanent: false)
    }
}
