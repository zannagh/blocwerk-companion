import Foundation

/// One scan of one hold, saved as `scan.json` in its folder.
struct HoldScanRecord: Codable, Equatable, Sendable, Identifiable {
    enum State: Codable, Equatable, Sendable {
        /// Pictures are being taken, or the app ended while they were.
        case capturing
        case captured
        case computed
        case failed(String)
    }

    var version = 1
    var id: UUID
    var name: String
    var way: HoldScanWay
    var createdAt: Date
    var device: String
    var system: String
    var state = State.capturing
    /// Only for the app's own guide: Apple's capture tells no box on a wall.
    var box: HoldBox?
    var times: [HoldStepTime] = []
    var result: HoldScanResult?
    /// Of the last computation, also of one that failed or ended the app.
    var memory: HoldScanMemory?
    /// The hold this scan's shape was sent to; nil for a scan that is not linked.
    var link: HoldScanLink?
    /// Places linked before whose shape is not known to be gone.
    var oldLinks: [HoldScanLink]?
    /// Why the last computation gave nothing new, where that does not change the state: an earlier model is kept, the
    /// iPhone was full, or the app ended.
    var problem: String?
    /// Nil while the pictures are here.
    var picturesAway: HoldPicturesAway?
}
