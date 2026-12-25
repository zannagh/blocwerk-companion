import Foundation

enum RecordingError: LocalizedError {
    case videoFailed(String)
    case depthEncodingFailed
    case outOfTimeToClose
    case paused
    case videoStalled
    case closingStalled

    var errorDescription: String? {
        switch self {
        case .videoFailed(let reason): "The video could not be written. \(reason)"
        case .depthEncodingFailed: "The depth data could not be encoded."
        case .outOfTimeToClose: "iOS ran out of background time before the recording was closed."
        case .paused: "The recording is paused."
        case .videoStalled:
            "The iPhone has not saved any video for \(Int(CaptureRecorder.stallLimit)) seconds."
        case .closingStalled:
            "The iPhone did not finish saving the video within \(CaptureRecorder.closingLimit) seconds."
        }
    }
}
