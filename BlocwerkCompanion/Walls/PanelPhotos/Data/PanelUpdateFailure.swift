/// Why the update the photos were sent for did not work.
struct PanelUpdateFailure: Equatable, Sendable {
    let reason: String?
    /// It was to start the wall over: "Send" would send a usual update instead.
    let startedOver: Bool

    var text: String {
        let next = startedOver
            ? "Your photos are still here. To start over again, change them if needed and send them below, under \u{201C}The wall "
                + "was fully reset?\u{201D}. Send above sends a usual update."
            : "Your photos are still here: change them or send them again."
        return "\(UpdateRunCopy.failedTitle). \(UpdateRunCopy.failedText(reason)) \(next)"
    }
}
