import Foundation

extension CaptureRecorder {
    /// Closes the video, saves the mesh, hashes the files and writes the final manifest. After a
    /// failure, or when the task is cancelled, what was written is kept and the manifest has no
    /// file list, which marks it incomplete.
    func finish(mesh: MeshSnapshot? = nil) async throws -> RecordingStats {
        // Nothing is written after this: an incomplete package may be recovered.
        defer { OpenPackages.shared.close(directory) }
        guard !isClosed, !manifest.segments.isEmpty else {
            isClosed = true
            return stats
        }
        isClosed = true
        plan = nil
        var problem: (any Error)?
        do {
            // The frames are on disk even if the app is suspended before the end.
            try await saveManifest()
        } catch {
            problem = error
        }
        do {
            try await closeSegment()
        } catch {
            problem = error
        }
        do {
            try saveMesh(mesh)
            let files = hasBrokenVideo ? [] : try describeFiles()
            manifest.files = failure == nil && problem == nil ? files : []
        } catch is CancellationError {
            problem = problem ?? RecordingError.outOfTimeToClose
        } catch {
            problem = problem ?? error
        }
        try await saveManifest()
        if manifest.isComplete {
            journal?.close()
            journal = nil
            try? FileManager.default.removeItem(at: package.url(FrameJournal.fileName))
        } else if hasBrokenVideo, failure == nil, problem == nil, !Task.isCancelled {
            await completeBroken()
        }
        if let problem {
            throw problem
        }
        return stats
    }

    /// Closes a piece on the side, so that recording goes on. A failure is noted at once: the
    /// next frame stops the recording instead of the pause or the finish finding it later, and a
    /// finish beside a pause that still waits for other pieces knows the package is incomplete.
    func close(_ video: any VideoEncoding) {
        let limit = closingLimit
        closingPieces.append(Task {
            do {
                try await video.finish(within: limit)
            } catch {
                closingError = closingError ?? error
                failure = failure ?? error.localizedDescription
                throw error
            }
        })
    }

    /// Closes the open piece and waits for the earlier ones, all of them before it throws: no
    /// file is hashed while it is still being written. The pieces stay listed until they are
    /// closed: a finish during a pause that is still closing waits for the same ones.
    ///
    /// A segment of one frame lasts one frame interval, so its start comes before its end.
    func closeSegment() async throws {
        refusals = nil
        if let output = segment {
            segment = nil
            if manifest.segments[output.index].endTime <= manifest.segments[output.index].startTime {
                manifest.segments[output.index].endTime += 1 / Double(framesPerSecond)
            }
            close(output.video)
        }
        let pieces = closingPieces
        var problem: (any Error)?
        for piece in pieces {
            do {
                try await piece.value
            } catch {
                problem = problem ?? error
            }
        }
        closingPieces.removeAll { pieces.contains($0) }
        if let problem {
            failure = failure ?? problem.localizedDescription
            throw problem
        }
    }

    func writeManifest() throws {
        let data = try CaptureManifest.encoder().encode(manifest)
        try package.write(data, to: CaptureManifest.fileName)
    }

    /// Encodes a copy of the manifest off the actor (it lists every frame), then writes it.
    func saveManifest() async throws {
        let data = try await Self.encode(manifest)
        try package.write(data, to: CaptureManifest.fileName)
    }

    /// For a pause: a finish beside it writes the last manifest itself, and the pause's copy, made before the file list
    /// was there, must not replace it. Nothing may wait between the check and the write.
    func saveManifestUnlessClosed() async throws {
        let data = try await Self.encode(manifest)
        guard !isClosed else {
            return
        }
        try package.write(data, to: CaptureManifest.fileName)
    }

    @concurrent
    private static func encode(_ manifest: CaptureManifest) async throws -> Data {
        try CaptureManifest.encoder().encode(manifest)
    }

    private func saveMesh(_ mesh: MeshSnapshot?) throws {
        guard let mesh, mesh.faceCount > 0 else {
            return
        }
        try package.createDirectories(["mesh"])
        extraFiles.append(try package.write(PLYWriter.data(for: mesh), to: Self.meshName))
        manifest.mesh = MeshFile(file: Self.meshName)
    }

    private func describeFiles() throws -> [PackageFile] {
        var files = [PackageFile]()
        for video in manifest.segments.flatMap(\.videos) {
            files.append(try package.describe(video.file))
        }
        return files + depthFiles + extraFiles
    }
}
