import Foundation

/// A saved scan with its folder.
struct HoldScanItem: Identifiable, Equatable, Sendable {
    let folder: HoldScanFolder
    var record: HoldScanRecord
    var pictures: Int
    /// Room the scan takes, with all its files.
    var bytes: Int64 = 0

    var id: UUID { record.id }

    var canCompute: Bool { pictures >= HoldReconstruction.fewestPictures }

    var hasModel: Bool { record.state == .computed }

    var wayTitle: String { record.way.title }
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
