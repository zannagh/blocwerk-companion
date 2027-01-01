import Foundation

/// The two model files of a hold: the shape, and of a split one the shape with what was cut off.
struct HoldShapeFiles {
    var model: URL
    /// Nil keeps no second shape.
    var wholeModel: URL?

    /// Writes the models of a cut and removes a second one of an earlier run. Both are written aside first: a write
    /// that fails, as on a full iPhone, leaves the earlier models as they were.
    /// - Returns: the numbers of the second shape, nil where there is none.
    func write(_ cut: HoldCut, as file: HoldModelFile) throws -> HoldModelNumbers? {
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
            try whole.write(to: wholeAside)
            let bytes = try wholeAside.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            other = HoldModelNumbers(size: mesh.size, triangles: mesh.triangleCount, modelBytes: bytes)
        }
        var shape = file
        shape.mesh = cut.mesh
        try shape.write(to: aside)
        if let wholeModel, let wholeAside {
            if other == nil {
                try? FileManager.default.removeItem(at: wholeModel)
            } else {
                _ = try FileManager.default.replaceItemAt(wholeModel, withItemAt: wholeAside)
            }
        }
        _ = try FileManager.default.replaceItemAt(model, withItemAt: aside)
        return other
    }
}
