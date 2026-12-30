import Foundation

/// What a standing line's button opens over the wall page.
enum WallStandingSheet: Identifiable, Hashable {
    case process(scanId: UUID)
    case checkModel(scanId: UUID)
    /// The Wall scan tool, to record another scan or to upload a saved one.
    case scanAgain(since: Date)

    var id: Self { self }
}
