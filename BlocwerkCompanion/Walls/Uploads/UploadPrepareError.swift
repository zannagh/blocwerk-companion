import Foundation

/// Why a picked file was not turned into an upload; the sentence is what the member reads.
enum UploadPrepareError: Error, Equatable {
    case notAnImage
    case photoTooLarge
    case clipTooLarge
    case unreadable
    case metadataNotStripped

    var message: String {
        switch self {
        case .notAnImage: "That photo could not be read. Pick another one."
        case .photoTooLarge: "This photo is over 20 MB even after shrinking it. Pick another one."
        case .clipTooLarge: "This clip is over 1 GiB. Trim or compress it and add it again."
        case .unreadable: "That file could not be read. Pick another one."
        case .metadataNotStripped: "This clip could not be prepared without its location. Pick another clip."
        }
    }
}
