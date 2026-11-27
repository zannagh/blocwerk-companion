import Foundation

enum RecordingError: LocalizedError {
    case videoFailed(String)
    case depthEncodingFailed

    var errorDescription: String? {
        switch self {
        case .videoFailed(let reason): "The video could not be written. \(reason)"
        case .depthEncodingFailed: "The depth data could not be encoded."
        }
    }
}
