import Foundation

/// Where the confirmation of a scan-made model stands.
enum ScanProposalStage: Equatable, Sendable {
    /// The scan is processed; its state is read now and then.
    case waiting
    /// Waiting stopped (it took long, or reads failed); `reason` says which. Asked again only on a tap.
    case stopped(String)
    /// The proposal is on screen.
    case proposed
    /// Confirm or Scan again is on its way.
    case sending
    /// Confirmed: the model is the wall's, and its holds are being found.
    case confirmed
    /// Discarded: the wall is scanned again.
    case discarded
    /// Processing failed; `reason` is the instance's words.
    case failed(String)
    /// The instance has nothing to confirm any more (confirmed elsewhere, another model, an open update): its words.
    case conflict(String)
}
