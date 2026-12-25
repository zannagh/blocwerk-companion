/// What the reader has switched on to be shown on the photo.
struct HoldLayers: Equatable, Sendable {
    var outlines = true
    var names = false
    /// How often each area is used, on the photo under the holds.
    var heat = false
    /// Holds the last update did not find.
    var notFound = false
}
