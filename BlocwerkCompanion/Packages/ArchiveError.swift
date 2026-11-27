import Foundation

enum ArchiveError: LocalizedError {
    case tooLarge
    case notEnoughSpace(needed: Int64, free: Int64)

    var errorDescription: String? {
        switch self {
        case .tooLarge: "The capture is larger than 4 GB and cannot be exported as one file."
        case .notEnoughSpace(let needed, let free):
            "Exporting needs \(needed.formatted(.byteCount(style: .file))) of free space for a copy of the capture; "
                + "\(free.formatted(.byteCount(style: .file))) are free. Delete other captures or data first."
        }
    }
}
