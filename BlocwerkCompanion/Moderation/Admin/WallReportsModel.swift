import Foundation
import Observation

/// A wall's report queue for its admins: open reports, or all of them, and Remove or Dismiss on each.
@MainActor
@Observable
final class WallReportsModel {
    let wallId: UUID
    var showsAll = false
    private(set) var reports: [WallReport]?
    private(set) var failure: String?
    /// The report being removed or dismissed.
    private(set) var working: UUID?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var openCount: Int {
        reports?.filter(\.isOpen).count ?? 0
    }

    func load(from service: (any WallModerationService)?) async {
        guard let service else {
            return
        }
        do {
            reports = try await service.reports(wallId: wallId, openOnly: !showsAll)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = ModerationServices.message(for: error, doing: "list the reports")
        }
    }

    func dismiss(_ report: WallReport, with service: (any WallModerationService)?) async {
        await handle(report, with: service) { try await $0.dismiss(wallId: self.wallId, reportId: report.id) }
    }

    func remove(_ report: WallReport, with service: (any WallModerationService)?) async {
        await handle(report, with: service) { try await $0.remove(wallId: self.wallId, reportId: report.id) }
    }

    /// Runs one action, then reads the list again: removing content closes the other reports on it too.
    private func handle(
        _ report: WallReport, with service: (any WallModerationService)?,
        _ action: @escaping (any WallModerationService) async throws -> WallReport
    ) async {
        guard let service, working == nil else {
            return
        }
        working = report.id
        defer { working = nil }
        do {
            _ = try await action(service)
            failure = nil
        } catch {
            failure = ModerationServices.message(for: error, doing: "change the report")
            return
        }
        await load(from: service)
    }
}
