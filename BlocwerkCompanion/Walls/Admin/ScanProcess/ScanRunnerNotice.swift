import Foundation

/// Whether a scan computer can take the scan now (`runner` of the process panel): a notice only, starting is never
/// blocked. The server words it; `state` is `Online`, `Busy`, `WillWake` or `None` (with `reason` `NoRunner`, `Paused` or
/// `NoCreateRunner`). A state this app does not know is shown by its message all the same.
struct ScanRunnerNotice: Codable, Equatable, Sendable {
    let state: String
    let reason: String?
    /// One plain sentence; nil while a scan computer is online.
    let message: String?
    let lastSeenAt: Date?

    /// What to tell before the scan is processed, or nil when there is nothing to tell.
    var text: String? {
        guard state != "Online", let message, !message.isEmpty else {
            return nil
        }
        return message
    }

    /// No scan computer can take the scan now (a wall's first model with none that makes one, none online, all paused):
    /// worth a warning. A busy or waking one only informs.
    var isWarning: Bool {
        state == "None"
    }

    var noticeKind: BWNoticeKind {
        isWarning ? .warning : .info
    }
}
