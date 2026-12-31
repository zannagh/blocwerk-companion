import Observation
import RealityKit
import SwiftUI
import UIKit

/// Apple's guided capture: of an object for a loose hold, of an area for one on the wall.
@MainActor
@Observable
final class AppleHoldCapture {
    /// Lazy: SwiftUI makes this object again and again and keeps only the first.
    @ObservationIgnored private(set) lazy var session = ObjectCaptureSession()
    let way: HoldScanWay
    /// The words after the capture ended, nil while it runs. Empty when it ended as planned.
    private(set) var end: String?

    @ObservationIgnored private let log: HoldCaptureLog
    @ObservationIgnored private var savingSince: ContinuousClock.Instant?

    nonisolated static let longestSaving = Duration.seconds(15)

    static var isSupported: Bool { ObjectCaptureSession.isSupported }

    init(item: HoldScanItem) {
        way = item.record.way
        log = HoldCaptureLog(item: item)
    }

    /// Counted on disk, so it is right after a failure too.
    var savedPictures: Int { log.folder.pictureCount }

    var canFinish: Bool { session.numberOfShotsTaken >= HoldReconstruction.fewestPictures }

    /// Runs until the capture ends.
    func run() async {
        UIApplication.shared.isIdleTimerDisabled = true
        defer { UIApplication.shared.isIdleTimerDisabled = false }
        var configuration = ObjectCaptureSession.Configuration()
        do {
            try FileManager.default.createDirectory(at: log.folder.checkpoint, withIntermediateDirectories: true)
            configuration.checkpointDirectory = log.folder.checkpoint
        } catch {
            // It only speeds the computation up.
        }
        let updates = session.stateUpdates
        session.start(imagesDirectory: log.folder.pictures, configuration: configuration)
        for await state in updates {
            switch state {
            case .completed:
                close("")
                return
            case .failed(let error):
                close("\(error.localizedDescription) The pictures taken so far are saved.")
                return
            case .finishing:
                savingSince = savingSince ?? .now
            default:
                break
            }
        }
        // Apple's states ended without a last word.
        close("The capture stopped. The pictures taken so far are saved.")
    }

    /// The one button before the pictures: find the hold, then start. An area needs no box.
    func goOn() {
        if way == .looseObject, session.state == .ready {
            _ = session.startDetecting()
            return
        }
        log.captureStarts()
        session.startCapturing()
    }

    func finish() {
        savingSince = .now
        session.finish()
    }

    /// What the button that leaves does in a state of Apple's capture.
    enum Leaving {
        case finishes
        case waits
        case goes
        case cancels

        /// - Parameter waited: how long the pictures have been in saving.
        init(_ state: ObjectCaptureSession.CaptureState, waited: Duration = .zero) {
            self = switch state {
            case .capturing: .finishes
            // The pictures are still being saved: `run` ends the capture right after. Should Apple never say so, the
            // way out opens all the same.
            case .finishing, .completed: waited < AppleHoldCapture.longestSaving ? .waits : .goes
            default: .cancels
            }
        }
    }

    /// Leaving keeps the pictures: a running capture is finished, not cancelled, and the page stays until all are saved.
    /// - Returns: whether the page can go now.
    func leave() -> Bool {
        guard end == nil else {
            return true
        }
        switch Leaving(session.state, waited: savingSince?.duration(to: .now) ?? .zero) {
        case .finishes:
            finish()
            return false
        case .waits:
            return false
        case .goes:
            close("")
            return true
        case .cancels:
            session.cancel()
            return true
        }
    }

    func appIsVisible(_ isVisible: Bool) {
        guard session.state == .capturing || session.state == .detecting || session.state == .ready else {
            return
        }
        if isVisible {
            session.resume()
        } else {
            session.pause()
        }
    }

    private func close(_ words: String) {
        guard end == nil else {
            return
        }
        log.captureEnds()
        end = words
    }
}
