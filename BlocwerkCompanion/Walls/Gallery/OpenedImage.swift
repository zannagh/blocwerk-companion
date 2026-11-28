import Foundation

/// An index to open the lightbox on.
struct OpenedImage: Identifiable {
    let index: Int
    var id: Int { index }
}
