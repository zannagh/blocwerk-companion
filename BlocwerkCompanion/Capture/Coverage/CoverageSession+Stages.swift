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
        if stages.stage != stage {
            target = nil
            version += 1
        }
        let status = stages.status
        if stalls.note(summary, at: frame.timestamp), let advice = stallAdvice(for: frame.camera, stage: status) {
            return .stall(advice)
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

    /// One move towards the nearest weak surface; in the far passes towards wall not yet found.
    private mutating func stallAdvice(for camera: CoverageCamera, stage: StageStatus) -> StallAdvice? {
        let isFar = !stage.isComplete && (stage.stage == .farPass || stage.stage == .closingPass)
        let nearest = TargetFinder.nearest(in: map, camera: camera, needs: isFar ? [.notSeen] : nil)
            ?? TargetFinder.nearest(in: map, camera: camera)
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
        target = nil
        version += 1
    }
}
