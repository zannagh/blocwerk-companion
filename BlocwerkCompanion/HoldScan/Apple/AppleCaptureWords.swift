import RealityKit
import SwiftUI

/// Apple's states and hints in plain words.
enum AppleCaptureWords {
    static func text(
        state: ObjectCaptureSession.CaptureState, feedback: Set<ObjectCaptureSession.Feedback>, way: HoldScanWay
    ) -> String {
        if let hint = hint(feedback) {
            return hint
        }
        return switch state {
        case .initializing: "Starting the camera"
        case .ready:
            way == .looseObject
                ? "Put the hold in the middle of the picture" : "Put the hold in the middle, with some wall round it"
        case .detecting: "Check the box. Drag its sides until the whole hold is inside"
        case .capturing:
            way == .looseObject
                ? "Walk slowly round the hold until the ring is full"
                : "Move slowly round the hold: from the front, the sides, above and below"
        case .finishing: "Saving the pictures"
        case .completed: "Done"
        case .failed: "The capture stopped"
        @unknown default: ""
        }
    }

    /// The most important hint only: several at once cannot be followed.
    private static func hint(_ feedback: Set<ObjectCaptureSession.Feedback>) -> String? {
        let hints: [(ObjectCaptureSession.Feedback, String)] = [
            (.environmentTooDark, "It is too dark here"),
            (.objectNotDetected, "The hold was not found. Move closer or change the angle"),
            (.movingTooFast, "Move more slowly"),
            (.outOfFieldOfView, "Point the camera at the hold"),
            (.objectTooClose, "Move back a little"),
            (.objectTooFar, "Move closer"),
            (.environmentLowLight, "More light would help"),
        ]
        return hints.first { feedback.contains($0.0) }?.1
    }
}
