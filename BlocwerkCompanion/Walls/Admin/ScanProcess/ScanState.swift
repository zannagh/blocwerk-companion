import Foundation

/// Where a scan is once its upload began (the server's `WallCaptureStatus`, 11 to 17 after the package arrived), and what
/// each state allows (`ScanStates` on the server). Read from the number or the name; anything else is still uploading.
enum ScanState: Int, Codable, Sendable, CaseIterable {
    case uploading = 0
    case received = 11
    case queued = 12
    case processing = 13
    case importing = 14
    case imported = 15
    case failed = 16
    /// A scan of a wall without a model made a model that waits for the admin's confirmation.
    case modelProposed = 17

    private static let names: [String: ScanState] = [
        "Received": .received, "ProcessingQueued": .queued, "Processing": .processing, "Importing": .importing,
        "Imported": .imported, "ProcessingFailed": .failed, "ModelProposed": .modelProposed,
    ]

    init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let number = try? value.decode(Int.self) {
            self = ScanState(rawValue: number) ?? .uploading
        } else {
            self = Self.names[try value.decode(String.self)] ?? .uploading
        }
    }

    /// The web's line for the state when the scan has no stage text of its own.
    var label: String {
        switch self {
        case .uploading: "Uploading"
        case .received: "Received, waiting for processing"
        case .queued: "Waiting to be processed"
        case .processing: "Processing"
        case .importing: "Preparing the update"
        case .imported: "Update ready for review"
        case .failed: "Processing failed"
        case .modelProposed: "3D model ready to confirm"
        }
    }

    /// A job or an import works on it: the page reads the list again while one does.
    var isBusy: Bool {
        self == .queued || self == .processing || self == .importing
    }

    /// Processing may start (or start again): received and never processed, or failed.
    var mayStart: Bool {
        self == .received || self == .failed
    }
}
