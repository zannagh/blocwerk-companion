import Foundation

extension CoverageSession {
    /// Moves the stages on with this frame and picks the stage's hint: a part of the wall in the
    /// strips and special areas (v2's ranked target, focused on the stage), a distance or the
    /// way back to the start in the far passes.
    mutating func stageHint(for frame: CoverageFrame, observation: FrameObservation) -> CaptureHint? {
        let summary = map.summary
        let stage = stages.stage
        let special = stage == .specialAreas
            ? TargetFinder.weakArea(in: map, camera: frame.camera, focus: .specialAreas) : 0
        stages.update(StageInput(
            timestamp: frame.timestamp, cameraPosition: frame.camera.position,
            distance: observation.medianDistance, summary: summary, specialWeakArea: special))
        let status = stages.status
        if stages.stage != stage || status.isComplete {
            stalls.restart()
        }
        if stages.stage != stage {
            target = nil
            hintHold = HintHold()
            version += 1
        }
        if let movedOn = status.movedOnAt, frame.timestamp - movedOn < StageGoals.movedOnHintSeconds {
            if movedOn == frame.timestamp {
                hintHold = HintHold()
                stalls.restart()
            }
            target = nil
            return .stage(.movedOn(status.stage, fromTheSide: status.stripsFromTheSide && status.stage == .closeStrips))
        }
        if let stall = stallHint(for: frame, summary: summary, status: status) {
            return stall
        }
        guard !status.isComplete else {
            target = nil
            return .stage(.allDone)
        }
        switch status.stage {
        case .farPass, .closingPass:
            target = nil
            return farHint(status.stage, camera: frame.camera, distance: observation.medianDistance)
        case .closeStrips, .specialAreas:
            let focus: TargetFocus = status.stage == .closeStrips ? .mainSurfaces : .specialAreas
            target = TargetFinder.target(in: map, camera: frame.camera, previous: target, focus: focus)
            return target.map { TargetHint.hint(for: $0, map: map, camera: frame.camera) }
        }
    }

    /// The stall coach's hint, when filming has added nothing for a while. Not once the scan is
    /// done, and not in the closing pass (its own hint leads back to the start). In the far pass
    /// walking counts as progress, so only standing still stalls there.
    private mutating func stallHint(
        for frame: CoverageFrame, summary: CoverageSummary, status: StageStatus
    ) -> CaptureHint? {
        guard !status.isComplete, status.stage != .closingPass else {
            return nil
        }
        let isFar = status.stage == .farPass
        guard stalls.note(summary, walked: isFar ? frame.camera.position : nil, at: frame.timestamp),
              let advice = stallAdvice(for: frame.camera, isFar: isFar)
        else {
            return nil
        }
        return .stall(advice)
    }

    /// One move towards the nearest weak surface; in the far pass towards wall not yet found.
    private mutating func stallAdvice(for camera: CoverageCamera, isFar: Bool) -> StallAdvice? {
        let nearest = isFar
            ? TargetFinder.nearest(in: map, camera: camera, needs: [.notSeen])
            : TargetFinder.nearest(in: map, camera: camera)
        guard let nearest else {
            return nil
        }
        target = nearest
        return StallCoach.advice(for: nearest, map: map, camera: camera, isFarStage: isFar)
    }

    private func farHint(_ stage: ScanStage, camera: CoverageCamera, distance: Float?) -> CaptureHint {
        if let distance, distance < StageGoals.farFrom {
            return .stage(.stepBackFar(now: (distance * 10).rounded() / 10))
        }
        if stage == .closingPass, let start = stages.start, !stages.isNearStart(camera.position) {
            return .stage(.walkToStart(HintDirection(of: start, from: camera)))
        }
        return .stage(.walkAlong)
    }

    /// Goes on to the next stage now.
    mutating func skipStage() {
        stages.skip()
        stalls.restart()
        hintHold = HintHold()
        target = nil
        version += 1
    }
}
