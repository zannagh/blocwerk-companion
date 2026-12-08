/// What goes with a scan's upload: the wall's photos on this device, else the ones the scan already holds from an
/// earlier start (the draft may have been deleted since).
struct ScanPhotoChoice: Equatable, Sendable {
    var new: [ScanPhotoSource] = []
    var inScan = 0

    var count: Int {
        new.isEmpty ? inScan : min(new.count, ScanPhotoAdder.maxPhotos)
    }

    var title: String {
        if new.isEmpty {
            return inScan == 1 ? "1 photo already in this scan goes with it" : "\(inScan) photos already in this scan go with it"
        }
        return count == 1 ? "1 photo of this wall goes with the scan" : "\(count) photos of this wall go with the scan"
    }

    /// A scan goes up only with a photo: without one the instance cannot process it.
    func allowsUpload(wallChosen: Bool, isStarting: Bool) -> Bool {
        wallChosen && count > 0 && !isStarting
    }
}
