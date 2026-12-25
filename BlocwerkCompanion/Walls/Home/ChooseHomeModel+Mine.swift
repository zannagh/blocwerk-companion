import Foundation

extension ChooseHomeModel {
    /// The reader's own walls, as far as they are read.
    enum Mine: Equatable {
        case loading
        case loaded([MeWall])
        case failed
    }
}
