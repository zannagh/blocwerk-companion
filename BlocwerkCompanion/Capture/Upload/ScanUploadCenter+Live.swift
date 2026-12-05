import Foundation

extension ScanUploadCenter {
    /// Large files on the background session, small ones on a session of their own, both following the switch. One
    /// foreground session per setting, made once, so runs do not leave sessions behind.
    nonisolated static func liveUploader(api: ScanUploadAPI, allowsCellular: Bool) -> ScanUploader {
        ScanUploader(api: api, large: ScanBackgroundSender.shared, small: allowsCellular ? anyNetwork : wifiOnly)
    }

    private nonisolated static let wifiOnly = ForegroundScanFileSender(allowsCellular: false)
    private nonisolated static let anyNetwork = ForegroundScanFileSender(allowsCellular: true)
}
