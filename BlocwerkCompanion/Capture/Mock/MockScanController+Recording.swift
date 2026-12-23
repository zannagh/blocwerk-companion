import Foundation

extension MockScanController {
    func startRecording() {
        guard step == .ready else {
            return
        }
        var manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        manifest.synthetic = true
        recorder = CaptureRecorder(
            root: root, manifest: manifest, firstSegment: SegmentPlan(cameraLock: MockFrameRenderer.cameraLock),
            framesPerSecond: Int(path.framesPerSecond), origin: MockFrameRenderer.clockStart)
        frameIndex = 0
        stats = RecordingStats()
        errorMessage = nil
        session.isCounting = true
        for _ in 1..<max(options.stage ?? 1, 1) {
            session.skipStage()
        }
        step = .recording
        run()
    }

    func pause() async {
        guard step == .recording, let recorder else {
            return
        }
        step = .paused
        session.isCounting = false
        hints = []
        runner?.cancel()
        await runner?.value
        do {
            try await recorder.pause()
        } catch {
            errorMessage = error.localizedDescription
        }
        stats = await recorder.stats
    }

    /// The virtual camera never loses its origin.
    func resume() {
        guard step == .paused, let recorder else {
            return
        }
        step = .recording
        session.isCounting = true
        Task {
            await recorder.resume(SegmentPlan(cameraLock: MockFrameRenderer.cameraLock))
            run()
        }
    }

    func finish() async {
        guard step == .recording || step == .paused, let recorder else {
            return
        }
        step = .finishing
        session.isCounting = false
        hints = []
        runner?.cancel()
        await runner?.value
        let summary = coverage.summary
        let mesh = reveal.mesh
        await recorder.setCoverage(CoverageReport(summary))
        await recorder.setReferencePlane(coverage.reference)
        do {
            stats = try await recorder.finish(mesh: mesh)
        } catch {
            errorMessage = error.localizedDescription
            stats = await recorder.stats
        }
        result = CaptureResult(
            package: stats.frameCount > 0 ? recorder.directory : nil, stats: stats,
            greenFraction: summary.greenFraction, isComplete: await recorder.manifest.isComplete,
            meshFaces: mesh.faceCount, wallAngle: summary.wallAngle)
        self.recorder = nil
        step = .finished
    }

    /// Feeds the path's frames one after the other, at the path's frame rate times the speed.
    private func run() {
        runner = Task { [weak self] in
            let clock = ContinuousClock()
            while let self, !Task.isCancelled, self.frameIndex < self.path.frameCount {
                let started = clock.now
                if self.isHolding {
                    try? await Task.sleep(for: .milliseconds(200))
                    continue
                }
                await self.advance()
                let interval = Duration.seconds(1 / (self.path.framesPerSecond * self.options.speed))
                try? await clock.sleep(until: started + interval)
            }
            guard let self, !Task.isCancelled, self.options.autoFinish else {
                return
            }
            self.runner = nil
            await self.finish()
        }
    }

    private var isHolding: Bool {
        if let after = options.holdAfter, path.time(ofFrame: frameIndex) >= after {
            return true
        }
        guard let hold = options.holdAt else {
            return false
        }
        return coverage.summary.greenFraction >= hold
    }

    private func advance() async {
        let time = path.time(ofFrame: frameIndex)
        let pose = path.pose(at: time)
        // Depth at the phone's rate (10 per second): every frame at the path's 10 fps.
        let depthStride = max(Int((path.framesPerSecond * DepthSampler().interval).rounded()), 1)
        let withDepth = frameIndex % depthStride == 0
        guard let recorder else {
            return
        }
        // Filmed hand-held in portrait: the recorded pose is the sensor's.
        guard let frame = await renderer.render(
            pose: MockCameraPath.sensorPose(pose), time: time, withDepth: withDepth)
        else {
            // Skip a frame that could not be drawn rather than trying it forever.
            frameIndex += 1
            return
        }
        cameraTransform = pose
        // The mesh and its colours catch up about once a second, like on the phone.
        absorb(frame, includeOverlay: frameIndex % 10 == 0)
        var waits = 0
        while waits < 50, await !recorder.isReadyForFrame {
            try? await Task.sleep(for: .milliseconds(10))
            waits += 1
        }
        do {
            try await recorder.record(frame.sample)
        } catch {
            errorMessage = "Recording stopped: \(error.localizedDescription)"
        }
        frameIndex += 1
        if frameIndex % 10 == 0 {
            stats = await recorder.stats
        }
    }
}
