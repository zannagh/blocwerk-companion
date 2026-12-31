import Foundation

/// Keeps the record of a running capture on disk, for both the app's own guide and Apple's.
@MainActor
final class HoldCaptureLog {
    let folder: HoldScanFolder
    private(set) var record: HoldScanRecord
    private var since = ContinuousClock.now

    init(item: HoldScanItem) {
        folder = item.folder
        record = item.record
    }

    /// The hold is marked, the first picture comes next.
    func captureStarts(box: HoldBox? = nil) {
        record.box = box
        record.times.set(.mark, seconds: lap())
        save()
    }

    /// The pictures that are there are all there will be.
    func captureEnds() {
        guard record.state == .capturing else {
            return
        }
        record.times.set(.capture, seconds: lap())
        record.state = .captured
        save()
    }

    private func lap() -> Double {
        let now = ContinuousClock.now
        defer { since = now }
        return (now - since) / .seconds(1)
    }

    /// A full disk must not end the capture: without this file's newest state the pictures still count.
    private func save() {
        try? folder.write(record)
    }
}
