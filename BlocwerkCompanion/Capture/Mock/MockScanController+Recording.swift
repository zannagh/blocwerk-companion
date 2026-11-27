import Foundation

extension MockScanController {
    func startRecording() {
        guard step == .markWall, let box = wallBox.box else {
            return
        }
        var manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        manifest.synthetic = true
        manifest.wallBox = box.manifestPoints
        manifest.wallBoxReach = WallBoxReach(box)
        recorder = CaptureRecorder(
            root: root, manifest: manifest, framesPerSecond: Int(path.framesPerSecond))
        frameIndex = 0
        stats = RecordingStats()
        errorMessage = nil
        session.isCounting = true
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
            await recorder.resume(SegmentPlan())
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
        let mesh = wall.mesh
        await recorder.setCoverage(CoverageReport(summary))
        do {
            stats = try await recorder.finish(mesh: mesh)
        } catch {
            errorMessage = error.localizedDescription
            stats = await recorder.stats
        }
        result = CaptureResult(
            package: stats.frameCount > 0 ? recorder.directory : nil, stats: stats,
            greenFraction: summary.greenFraction, isComplete: await recorder.manifest.isComplete,
            meshFaces: mesh.faceCount)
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
        guard let hold = options.holdAt else {
            return false
        }
        return coverage.summary.greenFraction >= hold
    }

    private func advance() async {
        let time = path.time(ofFrame: frameIndex)
        let pose = path.pose(at: time)
        // Depth at 5 per second, like the phone.
        let withDepth = frameIndex % 2 == 0
        guard let frame = await renderer.render(pose: pose, time: time, withDepth: withDepth),
              let recorder
        else {
            return
        }
        cameraTransform = pose
        let update = session.observe(frame.coverage)
        coverage = update.display
        hints = update.hints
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
