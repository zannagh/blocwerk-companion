import Foundation

/// The body of a training split and its preview; the preview needs no stamp.
struct TrainingSplitRequest: Encodable {
    let stroke: [NormalizedPoint]
    var stamp: Int?
}
