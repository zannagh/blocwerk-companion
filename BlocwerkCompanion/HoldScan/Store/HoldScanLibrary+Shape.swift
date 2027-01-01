import Foundation

/// A split hold has two shapes. The climber says which one is the hold.
extension HoldScanLibrary {
    func changeShape(of id: UUID) {
        guard let item = item(id), item.hasOtherShape, var result = item.record.result else {
            return
        }
        result.changeShape()
        var record = item.record
        record.result = result
        save(record, in: item.folder)
    }
}
