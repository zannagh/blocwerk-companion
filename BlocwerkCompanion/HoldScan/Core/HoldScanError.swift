import Foundation

enum HoldScanError: LocalizedError, Equatable {
    case tooFewPictures(Int)
    /// The pictures of Apple's capture do not say where the camera was.
    case noPoses
    case notPlaced
    case noWall
    case emptyModel
    case nothingInTheMiddle
    case unreadableColours
    case stopped(String)

    var errorDescription: String? {
        switch self {
        case .tooFewPictures(let count):
            "\(count) pictures are too few. Take at least \(HoldReconstruction.fewestPictures)."
        case .noPoses:
            "The pictures do not say where the camera was, so the hold cannot be cut out of the wall. "
                + "Scan it again with “On the wall”."
        case .notPlaced: "The pictures could not be fitted together. Take them again, more slowly and with more light."
        case .noWall: "The wall behind the hold was not found in the pictures. Take them again with more wall in view."
        case .emptyModel: "The computation gave no shape."
        case .nothingInTheMiddle: "There is no hold in the middle of the box. Scan it again and tap the hold itself."
        case .unreadableColours: "The picture of the model cannot be read."
        case .stopped(let reason): reason
        }
    }
}
