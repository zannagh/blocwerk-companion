import Foundation

enum ArchiveError: LocalizedError {
    case tooLarge

    var errorDescription: String? {
        switch self {
        case .tooLarge: "The capture is larger than 4 GB and cannot be exported as one file."
        }
    }
}
