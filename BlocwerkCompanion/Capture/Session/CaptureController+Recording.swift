import ARKit

extension CaptureController {
    func startRecording() {
        guard step == .ready, canRecord else {
            return
        }
        let free = refreshStorage() ?? 0
        guard limits.canStart(freeBytes: free) else {
            let needed = limits.bytesToStart.formatted(.byteCount(style: .file))
            errorMessage = "Recording needs \(needed) of free space. Delete captures or other data first."
            return
        }
        packageWorldFrame = worldFrame
        var manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        manifest.synthetic = false
        let recorder = CaptureRecorder(
            root: PackageStore.defaultRoot, manifest: manifest, firstSegment: runLocked())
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
        let plan = runLocked()
        Task {
            await recorder.resume(plan)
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
        // The mesh in the package's origin, in case the origin is lost before finishing. After an
        // earlier rebuild, the part from before it is kept too.
        let snapshot = await Self.meshSnapshot(MeshAnchors(session.currentFrame?.anchors ?? []), worldFrame: 0)
        pausedMesh = meshRebuilt ? (pausedMesh?.merged(with: snapshot) ?? snapshot) : snapshot
        isClosingSegment = false
    }

    func finishRecording() async {
        guard step == .recording || step == .paused, let recorder else {
            return
        }
        // If the session lost the package's origin, only the mesh saved at the pause fits the
        // package. After a resume from the background ARKit rebuilt its mesh: the part from
        // before the pause is merged back in.
        let keepsOrigin = worldFrame == packageWorldFrame && !isRelocalizing
        step = .finishing
        endFrameIntake()
        let anchors = MeshAnchors(keepsOrigin ? session.currentFrame?.anchors ?? [] : [])
        let saved = keepsOrigin ? (meshRebuilt ? pausedMesh : nil) : pausedMesh
        let addsCurrent = keepsOrigin
        let summary = coverage.summary
        let reference = coverage.reference
        let closing = Task {
            await processor.stop()
            releaseCamera()
            let current = addsCurrent ? await Self.meshSnapshot(anchors, worldFrame: 0) : MeshSnapshot()
            let mesh = saved.map { $0.merged(with: current) } ?? current
            await recorder.setReferencePlane(reference)
            await recorder.setCoverage(CoverageReport(summary))
            return (try await recorder.finish(mesh: mesh), mesh.faceCount)
        }
        // Closing must also finish when the app is going to the background. If iOS runs out of
        // patience, cancelling skips the hashing and the package is saved as incomplete.
        let background = BackgroundActivity(name: "Close recording") { closing.cancel() }
        defer { background.end() }
        await complete(closing, recorder: recorder, greenFraction: summary.greenFraction)
    }

    private func complete(
        _ closing: Task<(RecordingStats, Int), any Error>, recorder: CaptureRecorder, greenFraction: Float
    ) async {
        var meshFaces: Int?
        do {
            let closed = try await closing.value
            stats = closed.0
            meshFaces = closed.1
        } catch {
            // Keep the first message: it names the cause if recording had already failed.
            errorMessage = errorMessage ?? "The recording could not be closed: \(error.localizedDescription)"
            stats = await recorder.stats
        }
        result = CaptureResult(
            package: stats.frameCount > 0 ? recorder.directory : nil, stats: stats,
            greenFraction: greenFraction, isComplete: await recorder.manifest.isComplete,
            meshFaces: meshFaces.flatMap { $0 > 0 ? $0 : nil })
        lockWarning = nil
        self.recorder = nil
        worldMap = nil
        pausedMesh = nil
        meshRebuilt = false
        step = .finished
        refreshStorage()
    }

    private func beginSegment(with recorder: CaptureRecorder) {
        step = .recording
        processor.start(recorder)
        processor.coverage.setCounting(true)
        watchLimits()
    }

    /// Turns autofocus off, then locks the camera for the next segment and says what could be
    /// locked. The run comes first: with autofocus on, ARKit would keep moving the lens.
    private func runLocked() -> SegmentPlan {
        session.run(CaptureConfiguration.make(autoFocus: false))
        let lock = cameraLock.lock()
        lockWarning = lock?.isFullyLocked == true ? nil : "The camera settings could not all be locked."
        return SegmentPlan(cameraLock: lock)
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
    static func meshSnapshot(_ anchors: MeshAnchors, worldFrame: Int) async -> MeshSnapshot {
        ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: worldFrame)
    }
}
