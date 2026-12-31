import RealityKit

/// The detail levels of Apple's computation. An iPhone has only `reduced`.
enum DetailLevel: String {
    case preview
    case reduced
    case medium
    case full
    case raw

    var name: String { rawValue }

    var detail: PhotogrammetrySession.Request.Detail {
        switch self {
        case .preview: .preview
        case .reduced: .reduced
        case .medium: .medium
        case .full: .full
        case .raw: .raw
        }
    }
}
