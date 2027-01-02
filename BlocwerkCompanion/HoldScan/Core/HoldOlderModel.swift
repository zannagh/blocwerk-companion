import Foundation

/// The models of a scan that an older build computed, closed from their own files. A cut model lies in the hold's own
/// axes, so nothing else is needed: not the pictures, and no computing.
struct HoldOlderModel: Sendable {
    let folder: HoldScanFolder
    /// How far above the wall the scan's models were cut, in metres.
    let cutHeight: Float
    /// This far below the cut, a point says that the file is not a model cut from its wall.
    private static let tolerance: Float = 0.0005

    /// One model file, closed and written beside the one it replaces.
    struct Closed: Sendable {
        var file: URL
        /// Nil for a model that stays as it is: closed already, or one that cannot be closed.
        var aside: URL?
        var numbers: HoldModelNumbers
    }

    /// - Returns: the shape without what was cut off, and the one with it where there is one.
    /// - Throws: only when writing fails, as on a full iPhone: it is then tried again another time.
    @concurrent
    func close() async throws -> (model: Closed, whole: Closed?) {
        let hold = try? HoldModelFile.read(folder.model)
        let model = try close(folder.model, hold: hold)
        guard FileManager.default.fileExists(atPath: folder.wholeModel.path) else {
            return (model, nil)
        }
        return (model, try close(folder.wholeModel, hold: hold))
    }

    private func close(_ url: URL, hold: HoldModelFile?) throws -> Closed {
        let bytes = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        let file = try? HoldModelFile.read(url)
        let body = file?.body ?? HoldMesh()
        var numbers = HoldModelNumbers(
            size: body.size, triangles: body.triangleCount, modelBytes: bytes, closed: file?.closing != nil)
        guard let file, let hold, file.closing == nil,
              file.mesh.positions.allSatisfy({ $0.z > cutHeight - Self.tolerance }),
              let closed = file.closed(colouredLike: hold.mesh)
        else {
            return Closed(file: url, numbers: numbers)
        }
        guard closed.closing != nil else {
            numbers.closed = true
            return Closed(file: url, numbers: numbers)
        }
        let aside = url.appendingPathExtension("closed")
        try closed.write(to: aside)
        let written = closed.body
        numbers = HoldModelNumbers(
            size: written.size, triangles: written.triangleCount,
            modelBytes: try URL(filePath: aside.path).resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0,
            closed: true)
        return Closed(file: url, aside: aside, numbers: numbers)
    }
}
