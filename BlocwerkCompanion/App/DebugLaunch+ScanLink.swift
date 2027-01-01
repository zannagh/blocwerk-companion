import UIKit

/// Linking without a scanner or a server: `-bwHoldScan YES -bwScanLinkSample YES` saves one finished scan and links it
/// to a wall in memory.
extension DebugLaunch {
    static var scanLinkSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwScanLinkSample")
        #else
        false
        #endif
    }

    /// The sample scan, not linked. Written once a launch, before the scans are read: its list is read again later.
    @MainActor
    static func writeScanLinkSample() {
        #if DEBUG
        guard scanLinkSample, !wroteScanLinkSample, let id = UUID(uuidString: "5A000000-0000-4000-8000-000000000001") else {
            return
        }
        let folder = HoldScanFolder(url: HoldScanStore().root.appending(path: id.uuidString, directoryHint: .isDirectory))
        wroteScanLinkSample = true
        var record = HoldScanRecord(
            id: id, name: "Blue crimp", way: .looseObject, createdAt: .now, device: "sample", system: "sample")
        record.state = .computed
        var mesh = HoldMesh()
        mesh.positions = [[0, 0, 0], [0.1, 0, 0], [0, 0.08, 0], [0.02, 0.02, 0.05]]
        mesh.normals = Array(repeating: [0, 0, 1], count: 4)
        mesh.textureCoordinates = [[0, 0], [1, 0], [0, 1], [0.5, 0.5]]
        mesh.indices = [0, 2, 1, 0, 1, 3, 1, 2, 3, 2, 0, 3]
        do {
            try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
            let blue = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).pngData { context in
                UIColor.systemBlue.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            }
            let colour = StoredZip.Entry(name: "hold_tex0.png", data: blue)
            try HoldModelFile(mesh: mesh, colour: colour).write(to: folder.model)
            try folder.write(record)
        } catch {
            assertionFailure("\(error)")
        }
        #endif
    }

    #if DEBUG
    @MainActor private static var wroteScanLinkSample = false
    #endif
}
