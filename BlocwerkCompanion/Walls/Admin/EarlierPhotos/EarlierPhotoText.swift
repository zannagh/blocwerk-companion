import Foundation

/// The website's words around removing an earlier photo for good.
enum EarlierPhotoText {
    static let about = "Photos an update has replaced. Old boulders are still shown on them. If somebody is in one and wants it gone, "
        + "tap the photo. You are asked before it is removed. Today's photos are not in this list: replace them with an "
        + "update."

    /// What the removal does, said before it.
    static let facts = [
        "A plain grey picture takes its place, for everybody, and the same picture in the gallery is deleted too. This "
            + "cannot be undone.",
        "Holds, boulders and their history stay.",
        "Other photos of that day and the 3D view stay, also when the same person is in them.",
    ]

    static func endsUndo(until: Date) -> String {
        "The last update of this wall can still be undone until \(day(until)). Without this photo it no longer can."
    }

    /// What a removal has not reached yet, said right after it. `scanOriginalStays` nil: not known, because its
    /// answer was lost or the photo was removed before.
    static func removed(scanOriginalStays: Bool?) -> String {
        let note = "The photo is removed here. A phone or tablet that is offline can keep its copy until it is online again, and "
            + "the iPhone app until it has an update that knows about removed photos. Backups lose the photo within 7 days, its "
            + "close-ups and uploads within 6 months. The same person may still be in a scan, a 3D view or a snapshot of that "
            + "day."
        return switch scanOriginalStays {
        case false?: note
        case true?:
            note + " The photo came with an iPhone scan, and it is not clear which of the scan's own photos it is. That one "
                + "stays until the scan's files are deleted."
        case nil:
            note + " If the photo came with an iPhone scan, one of the scan's own photos may stay until the scan's files are "
                + "deleted."
        }
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "en_GB")))
    }
}
