import Foundation

/// What a scan remembers of the shapes sent from it: its link, and older places its shape may still be at.
extension HoldScanLibrary {
    /// Linked to a new place. The one before is kept until its shape is known to be gone.
    func relink(to link: HoldScanLink, of id: UUID) {
        change(id) { record in
            var older = record.oldLinks ?? []
            if let last = record.link {
                older.append(last)
            }
            older.removeAll { $0.isSamePlace(as: link) }
            record.oldLinks = older.isEmpty ? nil : older
            record.link = link
        }
    }

    func unlink(_ id: UUID) {
        change(id) { $0.link = nil }
    }

    func forgetOldLink(_ old: HoldScanLink, of id: UUID) {
        change(id) { record in
            let older = (record.oldLinks ?? []).filter { $0 != old }
            record.oldLinks = older.isEmpty ? nil : older
        }
    }

    /// `record` with the links as they are now: they may have changed since it was copied.
    func withCurrentLinks(_ record: HoldScanRecord) -> HoldScanRecord {
        guard let current = item(record.id)?.record else {
            return record
        }
        var record = record
        (record.link, record.oldLinks) = (current.link, current.oldLinks)
        return record
    }

    private func change(_ id: UUID, _ edit: (inout HoldScanRecord) -> Void) {
        guard let item = item(id) else {
            return
        }
        var record = item.record
        edit(&record)
        save(record, in: item.folder)
    }
}
