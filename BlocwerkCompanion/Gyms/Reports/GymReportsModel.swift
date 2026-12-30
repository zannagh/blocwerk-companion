import Foundation
import Observation

/// A gym's reports, for its admins and moderators; anybody else reads a missing gym.
@MainActor
@Observable
final class GymReportsModel {
    /// The closed ones show too without it. The page reads again when it changes.
    var openOnly = true
    private(set) var gym: GymDetails?
    private(set) var reports: [GymReport] = []
    /// The gym is not there, or the reader does not help run it.
    private(set) var isMissing = false
    /// The instance has no route for a gym's reports.
    private(set) var isUnsupported = false
    private(set) var readError: String?
    private(set) var error: String?
    /// What was deleted or taken down last.
    private(set) var removed: GymReport?
    private(set) var isBusy = false

    /// The newest read; an older one that ends later changes nothing.
    @ObservationIgnored private var turn = 0
    let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    static let readAgain = "No answer came from the instance. The reports were read again and show what stands now."
    static let unknown = "No answer came, so it may or may not have been done. Pull down to read the reports again."

    @discardableResult
    func load() async -> Bool {
        turn += 1
        let asked = turn
        do {
            let found = try await service.details(of: gymId)
            var read: [GymReport]?
            if found?.isTeam == true {
                read = try await service.reports(of: gymId, openOnly: openOnly)
            }
            guard asked == turn, !Task.isCancelled else {
                return false
            }
            isMissing = found?.isTeam != true
            gym = isMissing ? nil : found
            (reports, isUnsupported, readError) = (read ?? [], !isMissing && read == nil, nil)
            return true
        } catch {
            if asked == turn, !Task.isCancelled {
                readError = ActivityError.message(for: error, doing: "load the reports")
            }
            return false
        }
    }

    /// Closes the report and leaves what was reported.
    func keep(_ report: GymReport) async {
        await run { try await service.keep(report: report.id, in: gymId) }
    }

    /// Deletes the comment or the clip, or takes the boulder down.
    func remove(_ report: GymReport) async {
        await run {
            try await service.remove(report: report.id, in: gymId)
            removed = report
        }
    }

    /// Read again either way: somebody else of the gym may have handled it meanwhile.
    private func run(_ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error, removed) = (true, nil, nil)
        defer { isBusy = false }
        do {
            try await change()
            await load()
        } catch {
            if APIError.isRefusal(error) {
                self.error = SectionChangeError.message(for: error, failed: "That didn't work")
                await load()
            } else {
                // The instance may have done it all the same: what stands is read, never guessed.
                self.error = await load() ? Self.readAgain : Self.unknown
            }
        }
    }
}
