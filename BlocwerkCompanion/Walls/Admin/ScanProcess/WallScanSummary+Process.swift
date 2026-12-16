import Foundation

/// What a scan row offers and says about the scan's processing and its retention.
extension WallScanSummary {
    /// The web's button: "Process this scan" (received, raw files kept), "Retry" (failed), "Process again" (imported), and
    /// "Check the 3D model" for a model waiting for confirmation; nil
    /// otherwise, also for an older server that does not send the state.
    var processTitle: String? {
        guard let status else {
            return nil
        }
        if status == .imported {
            return "Process again"
        }
        if status == .modelProposed {
            return "Check the 3D model"
        }
        guard status.mayStart, rawRemovedAt == nil, rawRemoving != true else {
            return nil
        }
        return status == .failed ? "Retry" : "Process this scan"
    }

    /// What retention did or will do: "raw files deleted on 3 Dec 2026", "deleted on … unless processed".
    var retentionNote: String? {
        if let rawRemovedAt {
            return "raw files deleted on \(Self.day(rawRemovedAt))"
        }
        if rawRemoving == true {
            return "deleting raw files"
        }
        guard let deletesAt else {
            return nil
        }
        let what = deletesScan == true ? "deleted on" : "raw files deleted on"
        return "\(what) \(Self.day(deletesAt))" + (status == .imported ? "" : " unless processed")
    }

    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "en_GB")))
    }
}
