import ARKit

extension CaptureController {
    func startRecording() {
        guard step == .markWall, canRecord, let box = wallBox.box else {
            return
        }
        let free = refreshStorage() ?? 0
        guard limits.canStart(freeBytes: free) else {
            let needed = limits.bytesToStart.formatted(.byteCount(style: .file))
            errorMessage = "Recording needs \(needed) of free space. Delete captures or other data first."
            return
        }
        packageWorldFrame = worldFrame
        firstWallBox = WallBoxRecord(box, worldFrame: 0)
        let manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        let recorder = CaptureRecorder(
            root: PackageStore.defaultRoot, manifest: manifest, firstSegment: lockedSegment())
        self.recorder = recorder
        stats = RecordingStats()
        result = nil
        errorMessage = nil
        beginSegment(with: recorder)
    }

    func resumeRecording() {
        guard step == .paused, canRecord, let recorder else {
            return
        }
        errorMessage = nil
        Task {
            await recorder.resume(lockedSegment())
            beginSegment(with: recorder)
        }
    }

    /// Closes the segment's video and keeps the package open. Also used when the app leaves the
    /// foreground, the session is interrupted or the iPhone gets hot.
    func pauseRecording() async {
        guard step == .recording, let recorder else {
            return
        }
        step = .paused
        isClosingSegment = true
        endFrameIntake()
        let closing = Task {
            await processor.stop()
            try await recorder.pause()
        }
        let background = BackgroundActivity(name: "Pause recording") { closing.cancel() }
        defer { background.end() }
        do {
            try await closing.value
        } catch {
            errorMessage = errorMessage ?? "The segment could not be closed: \(error.localizedDescription)"
        }
        stats = await recorder.stats
        worldMap = try? await session.currentWorldMap()
        isClosingSegment = false
    }

    func finishRecording() async {
        guard step == .recording || step == .paused, let recorder else {
            return
        }
        step = .finishing
        endFrameIntake()
        let anchors = MeshAnchors(session.currentFrame?.anchors ?? [])
        let meshFrame = worldFrame - packageWorldFrame
        let summary = coverage.summary
        let wallBoxRecord = firstWallBox
        let closing = Task {
            await processor.stop()
            releaseCamera()
            let mesh = await Self.meshSnapshot(anchors, worldFrame: meshFrame)
            await recorder.setWallBox(wallBoxRecord)
            await recorder.setCoverage(CoverageRecord(summary))
            return try await recorder.finish(mesh: mesh)
        }
        // Closing must also finish when the app is going to the background. If iOS runs out of
        // patience, cancelling skips the hashing and the package is saved as incomplete.
        let background = BackgroundActivity(name: "Close recording") { closing.cancel() }
        defer { background.end() }
        await complete(closing, recorder: recorder, greenFraction: summary.greenFraction)
    }

    private func complete(
        _ closing: Task<RecordingStats, any Error>, recorder: CaptureRecorder, greenFraction: Float
    ) async {
        var isComplete = true
        do {
            stats = try await closing.value
        } catch {
            // Keep the first message: it names the cause if recording had already failed.
            errorMessage = errorMessage ?? "The recording could not be closed: \(error.localizedDescription)"
            stats = await recorder.stats
            isComplete = false
        }
        result = CaptureResult(
            package: stats.frameCount > 0 ? recorder.directory : nil, stats: stats,
            greenFraction: greenFraction, isComplete: isComplete,
            meshFaces: await recorder.manifest.mesh?.faceCount)
        lockWarning = nil
        self.recorder = nil
        worldMap = nil
        step = .finished
        refreshStorage()
    }

    private func beginSegment(with recorder: CaptureRecorder) {
        // Before the lock: with autofocus on, ARKit would keep moving the lens.
        session.run(CaptureConfiguration.make(autoFocus: false))
        step = .recording
        processor.start(recorder)
        processor.coverage.setCounting(true)
        watchLimits()
    }

    /// Locks the camera for the next segment and says what could be locked.
    private func lockedSegment() -> SegmentPlan {
        let lock = cameraLock.lock()
        lockWarning = lock?.isFullyLocked == true ? nil : "The camera settings could not all be locked."
        return SegmentPlan(worldFrame: worldFrame - packageWorldFrame, cameraLock: lock)
    }

    private func endFrameIntake() {
        limitWatch?.cancel()
        processor.coverage.setCounting(false)
        hints = []
    }

    private func releaseCamera() {
        cameraLock.unlock()
        // No reset options: the world origin and the mesh stay.
        session.run(CaptureConfiguration.make())
    }

    @concurrent
    private static func meshSnapshot(_ anchors: MeshAnchors, worldFrame: Int) async -> MeshSnapshot {
        ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: worldFrame)
    }
}
