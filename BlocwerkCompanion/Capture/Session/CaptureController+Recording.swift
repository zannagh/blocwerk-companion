import ARKit

extension CaptureController {
    func startRecording() {
        guard step == .ready, canRecord else {
            return
        }
        let free = refreshStorage() ?? 0
        guard limits.canStart(freeBytes: free) else {
            let needed = limits.bytesToStart.formatted(.byteCount(style: .file))
            let minutes = Int(limits.maximumDuration / 60)
            errorMessage = "Recording needs \(needed) of free space, room for \(minutes) minutes; "
                + "\(free.formatted(.byteCount(style: .file))) is free. Delete captures or other data first."
            return
        }
        packageWorldFrame = worldFrame
        var manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        manifest.synthetic = false
        manifest.capture = CaptureSettings()
        let plan = runLocked()
        // The package counts from here: the time since the iPhone started is not to leave it.
        let recorder = CaptureRecorder(
            root: PackageStore.defaultRoot, manifest: manifest, firstSegment: plan,
            origin: session.currentFrame?.timestamp ?? ProcessInfo.processInfo.systemUptime,
            videoBroke: { [processor] in processor.report(.videoBroke($0)) })
        self.recorder = recorder
        ScanOwners.app.set(scanOwner, for: recorder.directory.lastPathComponent)
        openRaw(for: recorder)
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
        log("resumed")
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
        log("paused", ["message": errorMessage ?? ""])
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
        // The mesh in the package's origin, in case the origin is lost before finishing.
        meshArchive.pause(with: await Self.meshByAnchor(MeshAnchors(session.currentFrame?.anchors ?? [])))
        log("segmentClosed", ["frames": stats.frameCount, "worldMapSaved": worldMap != nil])
        raw?.flushSoon()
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
        log("finishing", ["keepsOrigin": keepsOrigin, "message": errorMessage ?? ""])
        let raw = raw
        step = .finishing
        endFrameIntake()
        let anchors = MeshAnchors(keepsOrigin ? session.currentFrame?.anchors ?? [] : [])
        let archive = meshArchive
        let summary = coverage.summary
        let reference = coverage.reference
        let closing = Task {
            await processor.stop()
            releaseCamera()
            if let raw {
                raw.close()
                await recorder.setRawFiles(await Self.describe(raw))
            }
            let mesh = archive.final(current: await Self.meshByAnchor(anchors), keepsOrigin: keepsOrigin)
            await recorder.setReferencePlane(reference)
            await recorder.setCoverage(CoverageReport(summary))
            return (try await recorder.finish(mesh: mesh), mesh.faceCount)
        }
        // Closing must also finish when the app is going to the background. If iOS runs out of
        // patience, cancelling skips the hashing and the package is saved as incomplete.
        let background = BackgroundActivity(name: "Close recording") { closing.cancel() }
        defer { background.end() }
        await complete(closing, recorder: recorder, summary: summary)
    }

    private func complete(
        _ closing: Task<(RecordingStats, Int), any Error>, recorder: CaptureRecorder, summary: CoverageSummary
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
            greenFraction: summary.greenFraction, isComplete: await recorder.manifest.isComplete,
            meshFaces: meshFaces.flatMap { $0 > 0 ? $0 : nil }, wallAngle: summary.wallAngle)
        lockWarning = nil
        note = nil
        closeRaw(of: recorder, keeping: stats.frameCount > 0)
        self.recorder = nil
        worldMap = nil
        meshArchive = MeshArchive()
        step = .finished
        refreshStorage()
    }

    private func beginSegment(with recorder: CaptureRecorder) {
        log("segmentStarted")
        step = .recording
        processor.start(recorder)
        processor.coverage.setCounting(true)
        watchLimits()
    }

    /// Sets the camera up for the next segment (`ExposurePolicy`: continuous autofocus, the
    /// shutter and ISO by hand, white balance locked) and says what it records with.
    private func runLocked() -> SegmentPlan {
        session.run(CaptureConfiguration.make())
        let lock = processor.camera.prepareRecording()
        let manual = lock?.exposureManual == true
        log("sessionRun", ["mode": "cameraSetup", "resetTracking": false, "manualExposure": manual])
        // White balance may lock up to a second later (it settles first); only exposure warns.
        lockWarning = manual ? nil : "The exposure could not be set; the camera chooses it."
        return SegmentPlan(cameraLock: lock)
    }

    private func endFrameIntake() {
        limitWatch?.cancel()
        processor.coverage.setCounting(false)
        hints = []
        isMovingTooFast = false
        target = nil
    }

    private func releaseCamera() {
        processor.camera.release()
        // No reset options: the world origin and the mesh stay.
        session.run(CaptureConfiguration.make())
        processor.camera.prepare(newSession: false)
        log("sessionRun", ["mode": "cameraUnlock", "resetTracking": false])
    }

    @concurrent
    static func describe(_ raw: RawCapture) async -> [PackageFile] {
        raw.describeFiles()
    }

    @concurrent
    static func meshByAnchor(_ anchors: MeshAnchors) async -> [UUID: MeshSnapshot] {
        ARMeshExtractor.byAnchor(anchors.anchors)
    }

    @concurrent
    static func meshSnapshot(_ anchors: MeshAnchors, worldFrame: Int) async -> MeshSnapshot {
        ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: worldFrame)
    }
}
