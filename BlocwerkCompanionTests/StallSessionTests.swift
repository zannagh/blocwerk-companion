import Foundation
import Testing
@testable import Blocwerk

/// How the stall coach ranks against the stage's own hint inside a session.
struct StallSessionTests {
    private func session(skipping skips: Int = 0) -> CoverageSession {
        var session = CoverageSession()
        session.setMesh(CoverageFixtures.wallMesh())
        session.isCounting = true
        for _ in 0..<skips {
            session.skipStage()
        }
        return session
    }

    /// Frames five times a second for `seconds`, the camera at `x(t)` and `z`, aimed at the wall.
    private func film(
        _ session: inout CoverageSession, from start: Double = 0, seconds: Double, z: Float, x: (Double) -> Float = { _ in 1 }
    ) -> [CaptureHint] {
        var hints: [CaptureHint] = []
        for step in 0..<Int(seconds * 5) {
            let time = start + Double(step) / 5
            let position = SIMD3<Float>(x(time), 0.5, z)
            let frame = CoverageFrame(
                camera: CoverageFixtures.camera(at: position, lookingAt: [position.x, 0.5, -2]),
                timestamp: time, depth: nil, exposureDuration: 0.002, ambientIntensity: nil)
            hints += session.observe(frame).hints
        }
        return hints
    }

    private func isStall(_ hint: CaptureHint) -> Bool {
        if case .stall = hint { true } else { false }
    }

    @Test func walkingAlongInTheFarPassIsProgress() {
        // A slow walk, 1.5 m in 12 s, past a wall that has been seen whole from the start.
        var walking = session()
        let walked = film(&walking, seconds: 12, z: 0.7) { Float(1.5 * $0 / 12) }

        #expect(!walked.contains(where: isStall))
    }

    @Test func theClosingPassKeepsItsWayBackToTheStart() {
        var session = session()
        _ = film(&session, seconds: 1, z: 0.7) { _ in -3 }
        for _ in 0..<3 {
            session.skipStage()
        }
        let hints = film(&session, from: 1, seconds: 12, z: 0.7) { _ in 3 }

        #expect(!hints.contains(where: isStall))
        #expect(hints.last.map { if case .stage(.walkToStart) = $0 { true } else { false } } == true)
    }

    @Test func noCoachingOnceAllStagesAreDone() {
        var session = session(skipping: 4)
        let hints = film(&session, seconds: 12, z: -1)

        #expect(hints.last == .stage(.allDone))
        #expect(!hints.contains(where: isStall))
    }

    @Test func standingStillInTheStripsGetsOneMove() {
        var session = session(skipping: 1)
        let hints = film(&session, seconds: 12, z: -1)

        #expect(hints.last.map(isStall) == true)
    }
}
