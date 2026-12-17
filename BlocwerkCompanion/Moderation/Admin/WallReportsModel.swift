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
    /// Counts loads: only the newest one's answer is shown (switching open/all quickly must not let a slower answer win).
    @ObservationIgnored private var generation = 0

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
        generation += 1
        let asked = generation
        let answer: Result<[WallReport], any Error>
        do {
            answer = .success(try await service.reports(wallId: wallId, openOnly: !showsAll))
        } catch {
            answer = .failure(error)
        }
        // A newer load (or a cancelled one) says nothing about what is on screen.
        guard asked == generation, !Task.isCancelled else {
            return
        }
        switch answer {
        case .success(let list):
            reports = list
            failure = nil
        case .failure(let error) where Self.isCancellation(error):
            return
        case .failure(let error):
            failure = ModerationServices.message(for: error, doing: "list the reports")
        }
    }

    private static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    func dismiss(_ report: WallReport, with service: (any WallModerationService)?) async {
        await handle(report, with: service) { try await $0.dismiss(wallId: self.wallId, reportId: report.id) }
    }

    func remove(_ report: WallReport, with service: (any WallModerationService)?) async {
        await handle(report, with: service) { try await $0.remove(wallId: self.wallId, reportId: report.id) }
    }

    /// Runs one action, then reads the list again: removing content closes the other reports on it too, and after a
    /// refusal a report another admin already handled goes away. The refusal stays shown.
    private func handle(
        _ report: WallReport, with service: (any WallModerationService)?,
        _ action: @escaping (any WallModerationService) async throws -> WallReport
    ) async {
        guard let service, working == nil else {
            return
        }
        working = report.id
        defer { working = nil }
        var refusal: String?
        do {
            _ = try await action(service)
        } catch {
            refusal = ModerationServices.message(for: error, doing: "change the report")
        }
        await load(from: service)
        if let refusal {
            failure = refusal
        }
    }
}
