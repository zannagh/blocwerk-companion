import Foundation

/// The two model files of a hold: the shape, and of a split one the shape with what was cut off.
struct HoldShapeFiles {
    var model: URL
    /// Nil keeps no second shape.
    var wholeModel: URL?

    /// Writes the models of a cut, both closed where they can be, and removes a second one of an earlier run. Both are
    /// written aside first: a write that fails, as on a full iPhone, leaves the earlier models as they were.
    /// - Returns: the numbers of the shape, and of the second one where there is one.
    @discardableResult
    func write(_ cut: HoldCut, as file: HoldModelFile) throws -> (shape: HoldModelNumbers, other: HoldModelNumbers?) {
        let (aside, wholeAside) = (model.appendingPathExtension("new"), wholeModel?.appendingPathExtension("new"))
        defer {
            for url in [aside, wholeAside].compactMap(\.self) {
                try? FileManager.default.removeItem(at: url)
            }
        }
        var other: HoldModelNumbers?
        if let mesh = cut.withNeighbour, let wholeAside {
            var whole = file
            whole.mesh = mesh
            other = try Self.write(whole, colouredLike: cut.mesh, to: wholeAside)
        }
        var shape = file
        shape.mesh = cut.mesh
        let numbers = try Self.write(shape, colouredLike: cut.mesh, to: aside)
        if let wholeModel, let wholeAside {
            if other == nil {
                try? FileManager.default.removeItem(at: wholeModel)
            } else {
                _ = try FileManager.default.replaceItemAt(wholeModel, withItemAt: wholeAside)
            }
        }
        _ = try FileManager.default.replaceItemAt(model, withItemAt: aside)
        return (numbers, other)
    }

    /// Closed, or as it is where no sound body comes of it: a scan does not fail for that.
    static func write(_ file: HoldModelFile, colouredLike hold: HoldMesh, to url: URL) throws -> HoldModelNumbers {
        let closed = file.closed(colouredLike: hold)
        let written = closed ?? file
        try written.write(to: url)
        let body = written.body
        let bytes = try URL(filePath: url.path).resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        return HoldModelNumbers(
            size: body.size, triangles: body.triangleCount, modelBytes: bytes, closed: closed != nil)
    }
}
