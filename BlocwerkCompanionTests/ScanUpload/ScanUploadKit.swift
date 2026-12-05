import CryptoKit
import Foundation
@testable import Blocwerk

/// A finished package on disk for the scan upload suites: two video pieces, a mesh, depth maps and a raw stream.
enum ScanUploadKit {
    static let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    static let names = [
        "video/seg0-000.mov", "video/seg0-001.mov", "mesh/arkit.ply",
        "depth/d000001.png", "depth/d000002.png", "confidence/d000001.png", "confidence/d000002.png",
    ]

    /// Writes the package into a fresh folder; answers the folder.
    /// `extraMaps` adds that many more depth maps (small files).
    static func package(large: Int = 4_000, small: Int = 300, raw: Bool = true, complete: Bool = true, extraMaps: Int = 0) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "scan-\(UUID().uuidString)")
        var manifest = CaptureManifest(
            scanId: UUID(), startedAt: Date(timeIntervalSince1970: 1_800_000_000),
            device: CaptureDevice(model: "iPhone17,1", osVersion: "26.1", appVersion: "0.3", appBuild: "12"))
        for (index, name) in names.enumerated() {
            let size = name.hasPrefix("depth") || name.hasPrefix("confidence") ? small : large
            manifest.files.append(try write(name, size: size, seed: index, in: folder))
        }
        for index in 0..<extraMaps {
            manifest.files.append(try write(String(format: "depth/e%06d.png", index), size: small, seed: 200 + index, in: folder))
        }
        if raw {
            manifest.rawFiles = [try write("raw/imu-gyro.csv", size: small, seed: 99, in: folder)]
        }
        if !complete {
            manifest.files = []
        }
        try CaptureManifest.encoder().encode(manifest).write(to: folder.appending(path: CaptureManifest.fileName))
        return folder
    }

    static func client(_ session: URLSession, _ base: URL, onUnauthorized: @escaping @Sendable () async -> Void = {}) -> APIClient {
        var client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)
        client.onUnauthorized = onUnauthorized
        return client
    }

    private static func write(_ name: String, size: Int, seed: Int, in folder: URL) throws -> PackageFile {
        let url = folder.appending(path: name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = Data((0..<size).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ seed) })
        try data.write(to: url)
        let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return PackageFile(name: name, bytes: size, sha256: sha)
    }
}
