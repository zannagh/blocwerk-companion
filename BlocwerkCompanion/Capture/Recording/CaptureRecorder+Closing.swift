import Foundation

extension CaptureRecorder {
    /// Closes the video, saves the mesh, hashes the files and writes the final manifest. After a
    /// failure, or when the task is cancelled, what was written is kept and the manifest says
    /// `complete: false`.
    func finish(mesh: MeshSnapshot? = nil) async throws -> RecordingStats {
        guard !isClosed, let log else {
            isClosed = true
            return stats
        }
        isClosed = true
        plan = nil
        var problem: (any Error)?
        do {
            try log.close()
            // The counts are on disk even if the app is suspended before the end.
            try writeManifest()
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
            manifest.files = try describeFiles()
        } catch is CancellationError {
            problem = problem ?? RecordingError.outOfTimeToClose
        } catch {
            problem = problem ?? error
        }
        manifest.error = failure ?? problem?.localizedDescription
        manifest.complete = manifest.error == nil
        try writeManifest()
        if let problem {
            throw problem
        }
        return stats
    }

    func closeSegment() async throws {
        guard let output = segment else {
            return
        }
        segment = nil
        do {
            try await output.video.finish()
        } catch {
            failure = failure ?? error.localizedDescription
            throw error
        }
    }

    func writeManifest() throws {
        let data = try CaptureManifest.encoder().encode(manifest)
        try package.write(data, to: CaptureManifest.fileName)
    }

    private func saveMesh(_ mesh: MeshSnapshot?) throws {
        guard let mesh, mesh.faceCount > 0 else {
            return
        }
        try package.createDirectories(["mesh"])
        extraFiles.append(try package.write(PLYWriter.data(for: mesh), to: Self.meshName))
        manifest.mesh = MeshInfo(
            file: Self.meshName, vertexCount: mesh.vertices.count, faceCount: mesh.faceCount,
            worldFrame: mesh.worldFrame)
    }

    private func describeFiles() throws -> [PackageFile] {
        var files = [PackageFile]()
        for video in manifest.segments.compactMap(\.video) {
            files.append(try package.describe(video.file))
        }
        files.append(try package.describe(CaptureManifest.framesFileName))
        return files + depthFiles + extraFiles
    }
}
