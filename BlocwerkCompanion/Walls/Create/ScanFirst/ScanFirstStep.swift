import Foundation

/// Where a wall made with "Scan it" stands: scan, upload with its panel photos, then the instance's answer to processing.
enum ScanFirstStep: Equatable, Sendable {
    /// No scan of this wall yet.
    case scan
    /// A scan was recorded; its upload has not started.
    case upload(CapturePackage)
    /// The upload runs, waits or stopped; its progress panel says which.
    case uploading(CapturePackage)
    /// The scan arrived; the instance is asked whether it can process it.
    case checking
    /// The instance can process the scan.
    case ready(UUID)
    /// The instance will not process it; `reason` is its own words. The photo path is offered instead.
    case refused(String)
    /// The question did not get an answer; asked again only on a tap.
    case failed(String)
    /// Processing started.
    case started
}
