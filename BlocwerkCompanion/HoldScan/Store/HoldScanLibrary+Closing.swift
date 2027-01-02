import Foundation

/// Models an older build computed are closed when the scans are shown.
extension HoldScanLibrary {
    /// One after the other, off the main thread.
    func closeOlderModels() {
        guard closingWork == nil else {
            return
        }
        closingWork = Task {
            for id in items.map(\.id) {
                await closeOlderModel(of: id)
            }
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
        let asides = [model, whole].compactMap(\.?.aside)
        defer { asides.forEach { try? FileManager.default.removeItem(at: $0) } }
        // Deleted or computed again in the meantime.
        guard let now = self.item(id), now.record.result?.closed == nil, isAtRest(id) else {
            return
        }
        do {
            for closed in [model, whole].compactMap(\.self) {
                if let aside = closed.aside {
                    _ = try FileManager.default.replaceItemAt(closed.file, withItemAt: aside)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        save(Self.record(of: now, model: model, whole: whole), in: now.folder)
    }

    private func isAtRest(_ id: UUID) -> Bool {
        progress?.id != id && !waiting.contains(id)
    }

    private static func record(
        of item: HoldScanItem, model: HoldOlderModel.Closed, whole: HoldOlderModel.Closed?
    ) -> HoldScanRecord {
        var record = item.record
        guard var result = record.result else {
            return record
        }
        let keepsPart = result.keepsPart == true
        let shown = keepsPart ? whole : model
        if let shown {
            (result.size, result.triangles) = (shown.numbers.size, shown.numbers.triangles)
            (result.modelBytes, result.closed) = (shown.numbers.modelBytes, shown.numbers.closed)
        } else {
            result.closed = false
        }
        if result.other != nil {
            result.other = (keepsPart ? model : whole)?.numbers ?? result.other
        }
        record.result = result
        // The server keeps what was sent; the page says so.
        if shown?.aside != nil {
            record.link?.isOfOlderShape = true
        }
        return record
    }
}
