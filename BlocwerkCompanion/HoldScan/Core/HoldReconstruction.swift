import Foundation
import RealityKit
import simd

/// Computes the model of one scan from its pictures, on the iPhone and, with more detail, on a Mac.
struct HoldReconstruction {
    static let fewestPictures = 12
    /// On an iPhone the saved pictures (4032 x 3024) go in at half the side. In a test on a Mac with an iPhone's limits
    /// for 4 GB, 41 full ones took 5.9 GB and half the side 2.8 GB, with the same shape.
    #if os(iOS)
    static let longestSide: Int? = 2016
    /// The app takes up to 80, but with the same limits 80 took 4.5 GB. The saved pictures stay complete.
    static let mostPictures: Int? = 40
    #else
    static let longestSide: Int? = nil
    static let mostPictures: Int? = nil
    #endif

    let folder: HoldScanFolder
    let record: HoldScanRecord
    var detail = PhotogrammetrySession.Request.Detail.reduced
    /// High finds more marks on plain holds, but placing the pictures took about twice as long in a test on a Mac.
    var sensitivity = PhotogrammetrySession.Configuration.FeatureSensitivity.normal
    /// Where the two models go.
    let uncut: URL
    let model: URL
    /// Where the model of a split hold with what was cut off goes; nil keeps none.
    var wholeModel: URL?
    /// Apple's saved progress. Used only for Apple's own pictures, see `configuration`.
    var checkpoint: URL?
    /// Only for the app's own pictures: Apple's pictures are read by Apple's computation itself.
    var longestSide = Self.longestSide
    /// As `longestSide`, only for the app's own pictures.
    var mostPictures = Self.mostPictures

    /// - Parameter progress: the step and how much of it is done, 0 to 1.
    @concurrent
    func run(
        progress: @escaping @Sendable (HoldStepTime.Step, Double) -> Void
    ) async throws -> (result: HoldScanResult, times: [HoldStepTime]) {
        let known = knownPoses()
        let count = record.way.usesAppleCapture ? folder.pictureCount : known.count
        guard count >= Self.fewestPictures else {
            throw HoldScanError.tooFewPictures(count)
        }
        // Asked first: after minutes of computing it would be too late.
        guard !record.way.isOnWall || known.count >= Self.fewestPictures else {
            throw HoldScanError.noPoses
        }
        // The model of an earlier run.
        try? FileManager.default.removeItem(at: uncut)
        let runner = SessionRunner(session: try makeSession())
        var clock = StepClock(progress: progress)
        guard record.way.isOnWall else {
            clock.start(.model)
            _ = try await runner.run([.modelFile(url: uncut, detail: detail)]) { progress(.model, $0) }
            let result = try finishLoose(pictures: count)
            return (result, clock.finish())
        }
        clock.start(.place)
        let first = try await runner.run([.poses, .pointCloud]) { progress(.place, $0) }
        let placement = try place(first, known: known)
        clock.start(.model)
        let geometry = PhotogrammetrySession.Request.Geometry(bounds: placement.modelBounds)
        _ = try await runner.run([.modelFile(url: uncut, detail: detail, geometry: geometry)]) { progress(.model, $0) }
        clock.start(.cut)
        let result = try cut(placement, pictures: count)
        return (result, clock.finish())
    }

    var configuration: PhotogrammetrySession.Configuration {
        var configuration = PhotogrammetrySession.Configuration()
        // iOS ends the app at once for a checkpoint with pictures handed over one by one (`HoldSamples`); a Mac takes it.
        configuration.checkpointDirectory = record.way.usesAppleCapture ? checkpoint : nil
        // On a wall there is no lone object to find: everything counts, and the box and the cut free the hold.
        configuration.isObjectMaskingEnabled = !record.way.isOnWall
        configuration.ignoreBoundingBox = record.way.isOnWall
        configuration.featureSensitivity = sensitivity
        configuration.sampleOrdering = .sequential
        return configuration
    }

    private var usedPictures: [HoldPicture] {
        folder.readPictures().spread(atMost: mostPictures)
    }

    var samples: HoldSamples {
        HoldSamples(folder: folder, pictures: usedPictures, longestSide: longestSide)
    }

    private func makeSession() throws -> PhotogrammetrySession {
        if record.way.usesAppleCapture {
            return try PhotogrammetrySession(input: folder.pictures, configuration: configuration)
        }
        return try PhotogrammetrySession(input: samples, configuration: configuration)
    }

    /// By picture number; for Apple's capture by the place of the file in the folder.
    private func knownPoses() -> [Int: simd_float4x4] {
        guard record.way.usesAppleCapture else {
            return Dictionary(uniqueKeysWithValues: usedPictures.compactMap { picture in
                picture.transform.map { (picture.number, $0) }
            })
        }
        guard record.way.isOnWall else {
            return [:]
        }
        var poses: [Int: simd_float4x4] = [:]
        for (index, file) in folder.imageFiles.enumerated() {
            autoreleasepool {
                poses[index] = (try? PhotogrammetrySample(contentsOf: file))?.camera?.transform
            }
        }
        return poses
    }

    private func place(
        _ results: [PhotogrammetrySession.Result], known: [Int: simd_float4x4]
    ) throws -> HoldPlacement {
        var computed: [Int: SIMD3<Float>] = [:]
        var points: [SIMD3<Float>] = []
        let files = folder.imageFiles.map(\.lastPathComponent)
        for result in results {
            if case .pointCloud(let cloud) = result {
                points = cloud.points.map(\.position)
            }
            guard case .poses(let poses) = result else {
                continue
            }
            for (sample, pose) in poses.posesBySample {
                let name = poses.urlsBySample[sample]?.lastPathComponent
                let number = record.way.usesAppleCapture ? name.flatMap { files.firstIndex(of: $0) } : sample
                if let number {
                    computed[number] = pose.translation
                }
            }
        }
        return try HoldPlacement.find(known: known, computed: computed, points: points, marked: record.box)
    }

    private func finishLoose(pictures: Int) throws -> HoldScanResult {
        // Read first: a model that cannot be read must not replace an earlier good one.
        let mesh = try HoldModelFile.read(uncut).mesh
        try Data(contentsOf: uncut).write(to: model, options: .atomic)
        if let wholeModel {
            try? FileManager.default.removeItem(at: wholeModel)
        }
        return HoldScanResult(
            pictures: pictures, size: mesh.size, triangles: mesh.triangleCount, modelBytes: Self.bytes(of: model))
    }

    private func cut(_ placement: HoldPlacement, pictures: Int) throws -> HoldScanResult {
        let file = try HoldModelFile.read(uncut)
        guard let cut = HoldCutter.cut(placement.inOwnAxes(file.mesh), width: placement.box.width) else {
            throw HoldScanError.nothingInTheMiddle
        }
        // A stopped computation leaves the earlier model as it was.
        try Task.checkCancellation()
        let (shape, other) = try HoldShapeFiles(model: model, wholeModel: wholeModel).write(cut, as: file)
        return HoldScanResult(
            pictures: pictures, takenPictures: folder.pictureCount, placedPictures: placement.placedPictures,
            size: shape.size,
            triangles: shape.triangles, modelBytes: shape.modelBytes, poseError: placement.fit.error,
            scale: placement.fit.scale, cutHeight: cut.height, wallOffset: placement.wallOffset, isFree: cut.isFree,
            isSplit: cut.isSplit ? true : nil, closed: shape.closed, other: other)
    }

    private static func bytes(of file: URL) -> Int {
        (try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int) ?? 0
    }
}
