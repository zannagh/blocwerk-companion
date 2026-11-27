enum PlaneFormat: Sendable {
    case float32Metres
    case uint8Confidence

    var bytesPerPixel: Int {
        switch self {
        case .float32Metres: 4
        case .uint8Confidence: 1
        }
    }
}
