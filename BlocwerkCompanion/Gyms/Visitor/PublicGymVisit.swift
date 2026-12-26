import Foundation

/// A gym to show a visitor, with the pages that stand over its own.
struct PublicGymVisit: Identifiable, Equatable {
    /// New each time, so that a second link to a gym that is open starts where it says.
    let id = UUID()
    let gymId: UUID
    var pages: [WallRoute] = []
}

extension PublicGymVisit {
    /// A link's pages; nil when one of them is not for a visitor.
    init?(pages: [WallRoute]) {
        guard case .gym(let gymId)? = pages.first,
              pages.dropFirst().allSatisfy({ PublicGymBrowser.allows($0, in: gymId) })
        else {
            return nil
        }
        self.init(gymId: gymId, pages: Array(pages.dropFirst()))
    }
}
