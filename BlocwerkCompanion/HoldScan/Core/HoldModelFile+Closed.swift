import simd

extension HoldModelFile {
    /// The whole body: what was measured and what was added to close it.
    var body: HoldMesh {
        var body = mesh
        if let closing {
            body.append(closing)
        }
        return body
    }

    /// This model as one closed body, its added faces in the hold's main colour. Nil where it cannot be closed.
    /// - Parameter hold: the surface the colour is taken from, where that is not the model's own: of a split hold the
    ///   shape without the neighbour's part.
    func closed(colouredLike hold: HoldMesh? = nil) -> HoldModelFile? {
        guard var added = HoldClosing.closing(of: mesh) else {
            return nil
        }
        let place = colour.flatMap { HoldMainColour.place(in: hold ?? mesh, picture: $0.data) } ?? .zero
        added.textureCoordinates = Array(repeating: place, count: added.positions.count)
        var result = self
        result.closing = added.triangleCount == 0 ? nil : added
        return result
    }
}
