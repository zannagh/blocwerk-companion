import Foundation

/// What a scan takes on the iPhone, as the list and its page say it: the model, which stays, and the pictures with all
/// else that only serves another computation. Without a model there is nothing but the pictures.
enum HoldSizesText {
    static func text(for item: HoldScanItem) -> String {
        guard item.hasModel else {
            return "Pictures \(size(item.bytes))"
        }
        let model = "Model \(size(item.bytes - item.pictureBytes))"
        return item.pictureBytes > 0 ? "\(model), pictures \(size(item.pictureBytes))" : model
    }

    static func size(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file))
    }
}
