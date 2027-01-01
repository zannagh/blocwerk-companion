import Foundation

enum RecordingError: LocalizedError {
    case videoFailed(VideoFailure)
    case depthEncodingFailed
    case outOfTimeToClose
    case paused
    case videoStalled
    case closingStalled

    var errorDescription: String? {
        switch self {
        case .videoFailed(let reason): "The video could not be written. \(reason.message)"
        case .depthEncodingFailed: "The depth data could not be encoded."
        case .outOfTimeToClose: "iOS ran out of background time before the recording was closed."
        case .paused: "The recording is paused."
        case .videoStalled:
            "The iPhone has not saved any video for \(Int(CaptureRecorder.stallLimit)) seconds."
        case .closingStalled:
            "The iPhone did not finish saving the video within \(CaptureRecorder.closingLimit) seconds."
        }
    }

    /// What the recording's log keeps of a failure: the words, and the codes behind them.
    static func logFields(of error: any Error) -> [String: String] {
        let failure: VideoFailure
        if case RecordingError.videoFailed(let reason) = error {
            failure = reason
        } else {
            failure = VideoFailure(error)
        }
        var fields = ["message": error.localizedDescription]
        fields["domain"] = failure.domain
        fields["code"] = failure.code.map(String.init)
        fields["underlying"] = failure.underlying
        return fields
    }
}
