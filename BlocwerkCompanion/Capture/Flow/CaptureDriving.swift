import Foundation

/// What the capture screen reads and calls. The phone's AR controller and the mock scan both
/// drive the same views through it.
@MainActor
protocol CaptureDriving: AnyObject {
    var step: CaptureStep { get }
    var coverage: CoverageDisplay { get }
    /// The one hint shown (empty or one entry).
    var hints: [CaptureHint] { get }
    /// The camera moves too fast: the amber ring shows.
    var isMovingTooFast: Bool { get }
    /// The part of the wall the hint points at.
    var target: HintTarget? { get }
    /// Errors and warnings, most important first.
    var notices: [String] { get }
    var stats: RecordingStats { get }
    var storage: StorageStatus? { get }
    var result: CaptureResult? { get }
    var canRecord: Bool { get }
    /// Shown on the screen when the capture is not a real one.
    var isMock: Bool { get }
    /// What a mock scan films, for its badge; nil for a real capture.
    var mockSceneTitle: String? { get }

    /// A one-time note the climber can close (low light at the start of recording).
    var note: String? { get }

    func perform(_ action: CaptureAction)
}

extension CaptureDriving {
    var note: String? {
        nil
    }
}
