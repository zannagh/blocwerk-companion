import Foundation

/// What a standing line's button opens over the wall page.
enum WallStandingSheet: Identifiable, Hashable {
    case process(scanId: UUID)
    case checkModel(scanId: UUID)

    var id: Self { self }
}
