import UIKit

/// The panel photo a re-detect review draws its pictures on.
enum RedetectPhoto: Equatable {
    case loading
    case shown(UIImage)
    /// It could not be read, or it is not the photo the plan was made on.
    case missing

    var image: UIImage? {
        if case .shown(let image) = self { image } else { nil }
    }
}
