import CoreGraphics
import Foundation
import ImageIO
import simd
import UniformTypeIdentifiers

/// `make-synthetic-hold <folder>` writes a scan of a made-up wall, as the app's own guide would. The phone's world is
/// turned and shifted on purpose, its wall plane is 4 mm off and its camera places shake by 1.5 mm.
/// `make-synthetic-hold --check <hold.usdz>` measures a computed model against the made-up hold.
@main
struct MakeSyntheticHold {
    static func main() async throws {
        let arguments = CommandLine.arguments
        if arguments.count == 3, arguments[1] == "--check" {
            try check(URL(filePath: arguments[2]))
        } else if arguments.count == 2 {
            try await write(to: HoldScanFolder(url: URL(filePath: arguments[1], directoryHint: .isDirectory)))
        } else {
            print("Usage: make-synthetic-hold <folder> | --check <hold.usdz>")
        }
    }

    /// From the made-up wall to the phone's world.
    private static let world: simd_float4x4 = {
        var move = simd_float4x4(simd_quatf(angle: 0.7, axis: [0, 1, 0]))
        move.columns.3 = [1.2, 0.4, -2, 1]
        return move
    }()

    private static func write(to folder: HoldScanFolder) async throws {
        try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
        var shake = SeededGenerator(state: 3)
        let places = cameraPlaces()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for (index, place) in places.enumerated() {
                let error = SIMD3<Float>.random(in: -0.0015...0.0015, using: &shake)
                group.addTask { try takePicture(index + 1, from: place, error: error, into: folder) }
            }
            try await group.waitForAll()
        }
        let normal = world * SIMD4<Float>(0, 0, 1, 0)
        let point = world * SIMD4<Float>(0, 0, 0.004, 1)
        let plane = HoldPlane(point: SIMD3(point.x, point.y, point.z), normal: SIMD3(normal.x, normal.y, normal.z))
        var record = HoldScanRecord(
            id: UUID(), name: "Made-up hold", way: .wallGuide, createdAt: .now, device: "none", system: "0")
        record.state = .captured
        record.box = HoldBox(plane: plane, around: plane.point, width: 0.28)
        try folder.write(record)
        print("\(places.count) pictures in \(folder.url.path)")
    }

    /// Three rings round the hold and one place in front of it.
    private static func cameraPlaces() -> [SIMD3<Float>] {
        var places: [SIMD3<Float>] = [[0.01, 0.01, 0.42]]
        for (angle, count) in [(Float(22), 8), (45, 14), (65, 18)] {
            for index in 0..<count {
                let turn = Float(index) / Float(count) * 2 * .pi + angle
                let tilt = angle * .pi / 180
                places.append(0.4 * SIMD3(sin(tilt) * cos(turn), sin(tilt) * sin(turn), cos(tilt)))
            }
        }
        return places
    }

    private static func takePicture(_ number: Int, from place: SIMD3<Float>, error: SIMD3<Float>, into folder: HoldScanFolder) throws {
        let camera = SyntheticCamera.looking(from: place, at: [0, 0, 0.02], width: 2016, height: 1512)
        let image = try heic(camera.picture().colours, camera.width, camera.height)
        let depth = camera.picture(step: 8).depth
        var pose = world * camera.pose
        pose.columns.3 += SIMD4(error, 0)
        let columns = [pose.columns.0, pose.columns.1, pose.columns.2, pose.columns.3]
        let picture = HoldPicture(
            number: number, takenAt: .now, pose: columns.flatMap { [$0.x, $0.y, $0.z, $0.w] },
            focalLength: SIMD2(repeating: camera.focalLength), principalPoint: [1008, 756], width: camera.width,
            height: camera.height, depthWidth: camera.width / 8, depthHeight: camera.height / 8)
        try folder.write(picture, image: image, depth: depth.withUnsafeBytes { Data($0) })
    }

    private static func heic(_ colours: [UInt8], _ width: Int, _ height: Int) throws -> Data {
        let result = NSMutableData()
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue).union(.byteOrder32Little)
        guard let provider = CGDataProvider(data: Data(colours) as CFData),
              let image = CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info, provider: provider, decode: nil,
                shouldInterpolate: false, intent: .defaultIntent),
              let target = CGImageDestinationCreateWithData(result, UTType.heic.identifier as CFString, 1, nil)
        else {
            throw HoldScanError.stopped("No picture")
        }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        CGImageDestinationFinalize(target)
        return result as Data
    }

    /// How far the points of the model are from the made-up hold. The model's axes are those of the made-up wall.
    private static func check(_ file: URL) throws {
        let mesh = try HoldModelFile.read(file).mesh
        let errors = mesh.positions.map { abs(SyntheticWallScene.hold($0)) }.sorted()
        func text(_ metres: Float) -> String { String(format: "%.2f mm", metres * 1000) }
        print("Points: \(errors.count), median \(text(errors[errors.count / 2])), "
            + "95 % below \(text(errors[errors.count * 95 / 100])), worst \(text(errors.last ?? 0))")
    }
}
