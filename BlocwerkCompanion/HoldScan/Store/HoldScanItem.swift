import Foundation

/// A saved scan with its folder.
struct HoldScanItem: Identifiable, Equatable, Sendable {
    let folder: HoldScanFolder
    var record: HoldScanRecord
    var pictures: Int
    /// Room the scan takes, with all its files.
    var bytes: Int64 = 0
    /// Of `bytes`, what only serves another computation: pictures, depth, Apple's progress and the uncut model.
    var pictureBytes: Int64 = 0

    var id: UUID { record.id }

    var canCompute: Bool { record.picturesAway == nil && pictures >= HoldReconstruction.fewestPictures }

    var hasModel: Bool { record.state == .computed }

    var wayTitle: String { record.way.title }

    /// The model that is shown, shared and linked.
    var shownModel: URL { record.result?.keepsPart == true ? folder.wholeModel : folder.model }

    /// A split hold whose second shape is there to change to.
    var hasOtherShape: Bool {
        record.result?.other != nil && FileManager.default.fileExists(atPath: folder.wholeModel.path)
    }
}

extension HoldScanWay {
    var title: String {
        switch self {
        case .looseObject: "Loose on a table"
        case .wallGuide: "On the wall"
        case .wallArea: "On the wall, Apple's guide"
        }
    }
}
