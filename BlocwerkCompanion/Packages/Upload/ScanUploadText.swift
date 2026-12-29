import Foundation

/// What the saved scans list and the upload sheet say about an upload, in one line and a colour.
struct ScanUploadText: Equatable {
    var text: String
    var kind: BWNoticeKind

    /// Nil for a scan that was never uploaded.
    static func line(
        record: ScanUploadRecord?, progress: ScanUploadProgress?, waitingForNetwork: Bool, isRunning: Bool,
        needsUpdate: Bool = false
    ) -> ScanUploadText? {
        guard let record else {
            return nil
        }
        switch record.status {
        case .received:
            return ScanUploadText(text: "Received by the server, waiting for processing", kind: .success)
        case .stopped(let message):
            return ScanUploadText(text: message, kind: message == "Paused." ? .info : .danger)
        case .uploading:
            if needsUpdate {
                return ScanUploadText(text: ScanUploadError.appTooOld.message, kind: .warning)
            }
            if waitingForNetwork {
                return ScanUploadText(text: record.allowsCellular ? "Waiting for a network" : "Waiting for Wi-Fi", kind: .info)
            }
            guard isRunning, let progress else {
                return ScanUploadText(text: "Uploading; goes on when the app is open", kind: .info)
            }
            return running(progress)
        }
    }

    private static func running(_ progress: ScanUploadProgress) -> ScanUploadText {
        switch progress.phase {
        case .starting:
            ScanUploadText(text: "Asking the server what it still needs", kind: .info)
        case .sending:
            ScanUploadText(text: "Uploading \(percent(progress)) · \(bytes(progress))", kind: .accent)
        case .waiting(let error):
            ScanUploadText(text: error.message, kind: .warning)
        case .committing:
            ScanUploadText(text: "Finishing the upload", kind: .accent)
        case .received:
            ScanUploadText(text: "Received by the server, waiting for processing", kind: .success)
        }
    }

    static func percent(_ progress: ScanUploadProgress) -> String {
        "\(Int((progress.fraction * 100).rounded(.down))) %"
    }

    /// "1.2 GB of 4.6 GB".
    static func bytes(_ progress: ScanUploadProgress) -> String {
        let sent = progress.sentBytes.formatted(.byteCount(style: .file))
        let total = progress.totalBytes.formatted(.byteCount(style: .file))
        return "\(sent) of \(total)"
    }
}
