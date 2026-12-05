import Foundation

enum ArchiveError: LocalizedError {
    case tooLarge
    case notEnoughSpace(needed: Int64, free: Int64)

    var errorDescription: String? {
        switch self {
        case .tooLarge: "The capture is larger than 4 GB and cannot be exported as one file. " + Self.usbCopy
        case .notEnoughSpace(let needed, let free):
            "Exporting needs \(needed.formatted(.byteCount(style: .file))) of free space for a copy of the capture; "
                + "\(free.formatted(.byteCount(style: .file))) are free. " + Self.usbCopy
        }
    }

    /// Copying over a cable needs no second copy on the iPhone and no size limit.
    static let usbCopy = "Copy it to a Mac with a cable instead: Finder, your device, Files, Blocwerk, Scans."

}
