import ARKit
import Observation
import RealityKit

/// The app's own guided capture of a hold on the wall: mark it, set the box, walk round it. Pictures are taken by
/// themselves.
@MainActor
@Observable
final class HoldGuide {
    enum Phase: Equatable {
        case aiming
        case sizing
        case capturing
        case ended(String?)
    }

    private(set) var phase = Phase.aiming
    private(set) var words = "Point at the hold from the front and tap it"
    private(set) var box: HoldBox?
    private(set) var coverage = HoldCoverage()
    private(set) var field: HoldCoverage.Field?
    private(set) var pictures = 0

    /// Lazy: SwiftUI makes this object again and again and keeps only the first.
    @ObservationIgnored private(set) lazy var session = ARSession()
    @ObservationIgnored private let log: HoldCaptureLog
    @ObservationIgnored private let writer: HoldPictureWriter
    @ObservationIgnored private var observer: HoldGuideObserver?
    @ObservationIgnored private var taken: [SIMD3<Float>] = []
    @ObservationIgnored private var last: (pose: simd_float4x4, time: TimeInterval)?
    /// The picture the camera was asked for.
    @ObservationIgnored private var shot: (ticket: ShotTicket, since: ContinuousClock.Instant)?
    @ObservationIgnored private var asked = 0
    /// Words about a picture that failed. They stay a moment, and no picture is asked for meanwhile.
    @ObservationIgnored private var trouble: (words: String, since: ContinuousClock.Instant)?

    /// Keeps the computation short.
    static let mostPictures = min(80, PhotogrammetrySession.limits.maximumNumberOfInputImages)

    /// The camera may never answer a question that a call or another app cut off.
    private static let longestShot = Duration.seconds(3)
    private static let troubleTime = Duration.seconds(2)

    static var isSupported: Bool {
        ARWorldTrackingConfiguration.isSupported && ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)
    }

    init(item: HoldScanItem) {
        log = HoldCaptureLog(item: item)
        writer = HoldPictureWriter(folder: item.folder, device: item.record.device)
    }

    var canFinish: Bool { pictures >= HoldReconstruction.fewestPictures }

    /// Runs until the task is cancelled, ten looks a second.
    func run() async {
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.vertical, .horizontal]
        configuration.frameSemantics = .sceneDepth
        if let format = ARWorldTrackingConfiguration.recommendedVideoFormatForHighResolutionFrameCapturing {
            configuration.videoFormat = format
        }
        let observer = HoldGuideObserver { [weak self] reason in
            Task { @MainActor in
                self?.fail(reason)
            }
        }
        self.observer = observer
        session.delegate = observer
        session.run(configuration)
        UIApplication.shared.isIdleTimerDisabled = true
        while !Task.isCancelled {
            look()
            try? await Task.sleep(for: .milliseconds(100))
        }
        session.pause()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// Sets the box round the tapped place; again until the capture starts.
    /// - Parameter place: nil when there was no surface under the finger.
    func mark(_ place: SIMD3<Float>?) {
        guard phase == .aiming || phase == .sizing else {
            return
        }
        guard let place, let frame = session.currentFrame else {
            words = "Nothing was found there. Move the iPhone a little and tap again"
            return
        }
        let near = DepthCloud.points(in: frame).filter { simd_distance($0, place) < 0.4 }
        guard let plane = PlaneFit.wall(in: near, tolerance: 0.008) else {
            words = "The wall was not found. Show more of it round the hold and tap again"
            return
        }
        let camera = frame.camera.transform.columns.3
        box = HoldBox(
            plane: plane.facing([camera.x, camera.y, camera.z]), around: place, width: box?.width ?? 0.25)
        phase = .sizing
        words = "Make the box a little larger than the hold"
    }

    func resize(_ width: Float) {
        if phase == .sizing, let box {
            self.box = HoldBox(plane: box.plane, around: box.centre, width: width)
        }
    }

    func start() {
        guard phase == .sizing, let box else {
            return
        }
        log.captureStarts(box: box)
        phase = .capturing
    }

    func finish(_ reason: String? = nil) {
        guard phase == .capturing else {
            return
        }
        // A picture still on its way is not waited for.
        _ = shot?.ticket.take()
        shot = nil
        log.captureEnds()
        phase = .ended(reason)
    }

    /// The camera stopped for good, maybe before the first picture.
    private func fail(_ reason: String) {
        if phase == .capturing {
            finish("The camera stopped: \(reason) The \(pictures) pictures taken so far are saved.")
        } else if phase == .aiming || phase == .sizing {
            phase = .ended("The camera stopped: \(reason)")
        }
    }

    private func look() {
        giveUpLateShot()
        guard phase == .capturing, let box, let frame = session.currentFrame, frame.timestamp != last?.time else {
            return
        }
        let camera = frame.camera.transform
        let motion = Motion(from: last?.pose, to: camera, seconds: frame.timestamp - (last?.time ?? 0))
        last = (camera, frame.timestamp)
        guard case .normal = frame.camera.trackingState else {
            words = "The iPhone lost its place. Show the hold as before"
            return
        }
        let rule = HoldShotRule(box: box)
        let direction = rule.direction(of: camera)
        field = HoldCoverage.field(of: direction)
        let answer = rule.answer(camera: camera, speed: motion.speed, turn: motion.turn, taken: taken)
        if let trouble, trouble.since.duration(to: .now) < Self.troubleTime {
            words = trouble.words
            return
        }
        words = answer.words
        if answer == .shoot, shot == nil {
            shoot(direction, spare: frame.sceneDepth.flatMap { DepthPicture($0.depthMap) })
        }
    }

    /// Without this one lost answer would end all pictures.
    private func giveUpLateShot() {
        guard let shot, shot.since.duration(to: .now) > Self.longestShot, shot.ticket.take() else {
            return
        }
        self.shot = nil
        trouble = ("The camera did not answer. Trying again", .now)
    }

    private func shoot(_ direction: SIMD3<Float>, spare: DepthPicture?) {
        guard HoldScanStore.hasRoomForAPicture() else {
            finish("The iPhone is nearly full, so no more pictures are taken. The \(pictures) taken so far are saved.")
            return
        }
        let ticket = ShotTicket()
        shot = (ticket, .now)
        asked += 1
        let number = asked
        // @Sendable: ARKit does not say on which thread it answers, and without it Swift expects the main one.
        session.captureHighResolutionFrame { @Sendable [writer] frame, error in
            guard ticket.take() else {
                return
            }
            let result = Result {
                guard let frame else {
                    throw error ?? HoldScanError.stopped("The camera gave no picture.")
                }
                try writer.write(frame, number: number, spareDepth: spare)
            }
            let problem: String? = if case .failure(let error) = result { error.localizedDescription } else { nil }
            let cameraFailed = frame == nil
            Task { @MainActor in
                self.saved(direction, problem: problem, cameraFailed: cameraFailed)
            }
        }
    }

    private func saved(_ direction: SIMD3<Float>, problem: String?, cameraFailed: Bool) {
        shot = nil
        guard let problem else {
            pictures += 1
            taken.append(direction)
            coverage.add(direction)
            if pictures >= Self.mostPictures {
                finish()
            }
            return
        }
        // The camera is asked again a moment later; a picture that cannot be written ends the capture.
        if cameraFailed {
            trouble = ("No picture: \(problem) Trying again", .now)
        } else {
            finish("\(problem) The \(pictures) pictures taken so far are saved.")
        }
    }
}
