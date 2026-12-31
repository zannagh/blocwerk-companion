import ARKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers

/// Writes one camera frame as a picture with its pose, lens and depth.
struct HoldPictureWriter: Sendable {
    let folder: HoldScanFolder
    /// The iPhone's model, as in `iPhone17,1`.
    let device: String
    private let context = CIContext()

    init(folder: HoldScanFolder, device: String) {
        self.folder = folder
        self.device = device
    }

    /// - Parameter spareDepth: the depth of the frame just before: a full size picture may come without its own.
    func write(_ frame: ARFrame, number: Int, spareDepth: DepthPicture?) throws {
        let size = frame.camera.imageResolution
        let lens = CameraIntrinsics(matrix: frame.camera.intrinsics, width: Int(size.width), height: Int(size.height))
        let depth = frame.sceneDepth.flatMap { DepthPicture($0.depthMap) } ?? spareDepth
        let picture = HoldPicture(
            number: number, takenAt: .now, pose: frame.camera.transform.columnMajorElements,
            focalLength: [lens.fx, lens.fy], principalPoint: [lens.cx, lens.cy], width: lens.width, height: lens.height,
            depthWidth: depth?.width, depthHeight: depth?.height)
        try folder.write(picture, image: heic(of: frame), depth: depth?.data)
    }

    private func heic(of frame: ARFrame) throws -> Data {
        let image = CIImage(cvPixelBuffer: frame.capturedImage)
        guard let picture = context.createCGImage(image, from: image.extent) else {
            throw HoldScanError.stopped("A picture could not be saved.")
        }
        return try Self.heic(of: picture, exif: frame.exifData, device: device)
    }

    /// With the camera's own notes, which hold the focal length, and with the make and model of the camera.
    static func heic(of picture: CGImage, exif: [String: Any], device: String) throws -> Data {
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, UTType.heic.identifier as CFString, 1, nil)
        else {
            throw HoldScanError.stopped("A picture could not be saved.")
        }
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.9, kCGImagePropertyExifDictionary: exif,
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Apple", kCGImagePropertyTIFFModel: device],
        ]
        CGImageDestinationAddImage(target, picture, properties as CFDictionary)
        guard CGImageDestinationFinalize(target) else {
            throw HoldScanError.stopped("A picture could not be saved.")
        }
        return data as Data
    }
}
