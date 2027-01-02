import Foundation

/// Models an older build computed are closed when the scans are shown.
extension HoldScanLibrary {
    /// One after the other, off the main thread. The scans are read again once, at the end: there may be hundreds.
    func closeOlderModels() {
        guard closingWork == nil else {
            return
        }
        closingWork = Task {
            for id in items.map(\.id) {
                await closeOlderModel(of: id)
            }
            reload()
            closingWork = nil
        }
    }

    func closeOlderModel(of id: UUID) async {
        guard let item = item(id), item.hasModel, item.record.way.isOnWall, isAtRest(id),
              let result = item.record.result, result.closed == nil, let cutHeight = result.cutHeight
        else {
            return
        }
        let older = HoldOlderModel(folder: item.folder, cutHeight: cutHeight)
        guard let (model, whole) = try? await older.close() else {
            return
        }
        defer { [model, whole].compactMap(\.?.aside).forEach { try? FileManager.default.removeItem(at: $0) } }
        // Deleted or computed again in the meantime.
        guard let now = self.item(id), now.record.result?.closed == nil, isAtRest(id) else {
            return
        }
        put(model: model, whole: whole, in: now)
    }

    private func isAtRest(_ id: UUID) -> Bool {
        progress?.id != id && !waiting.contains(id)
    }

    /// The server keeps what was sent, so the record says that it is older before the file changes: the app may end in
    /// between, and the next try then finds the file closed already.
    private func put(model: HoldOlderModel.Closed, whole: HoldOlderModel.Closed?, in item: HoldScanItem) {
        let shown = item.record.result?.keepsPart == true ? whole : model
        var record = item.record
        if shown?.aside != nil, record.link != nil {
            record.link?.isOfOlderShape = true
            guard keep(record, in: item.folder) else {
                return
            }
        }
        var isShownReplaced = false
        do {
            for closed in [model, whole].compactMap(\.self) {
                if let aside = closed.aside {
                    try replaceFile(closed.file, aside)
                    isShownReplaced = isShownReplaced || closed.file == shown?.file
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            if !isShownReplaced {
                _ = keep(item.record, in: item.folder)
            }
            return
        }
        _ = keep(Self.record(record, model: model, whole: whole), in: item.folder)
    }

    /// The record with the numbers of the closed files. Of a file that cannot be read all numbers stay.
    private static func record(
        _ record: HoldScanRecord, model: HoldOlderModel.Closed, whole: HoldOlderModel.Closed?
    ) -> HoldScanRecord {
        var record = record
        guard var result = record.result else {
            return record
        }
        let keepsPart = result.keepsPart == true
        if let numbers = (keepsPart ? whole : model)?.numbers {
            (result.size, result.triangles) = (numbers.size, numbers.triangles)
            (result.modelBytes, result.closed) = (numbers.modelBytes, numbers.closed)
        } else {
            result.closed = false
        }
        if let second = keepsPart ? model : whole {
            if let numbers = second.numbers {
                result.other = result.other.map { _ in numbers }
            } else {
                result.other?.closed = false
            }
        }
        record.result = result
        return record
    }
}
