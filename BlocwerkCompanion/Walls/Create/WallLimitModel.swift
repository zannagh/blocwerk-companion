import Foundation
import Observation

/// The limit of walls of one's own on the "Create Wall" page, and asking for one more. An instance without the limit, or
/// one that can't be read just now, leaves the form as it is: it refuses in its own words.
@MainActor
@Observable
final class WallLimitModel {
    static let unclear = "No answer came from the instance. Open the page again to see whether your request is there."

    private(set) var allowance: WallAllowance?
    var reason = "" {
        didSet {
            if reason.count > WallMoreRequest.reasonLimit {
                reason = String(reason.prefix(WallMoreRequest.reasonLimit))
            }
        }
    }
    private(set) var error: String?
    private(set) var isBusy = false
    /// A request went through and the standing was not read since.
    private(set) var isSent = false

    var isWaiting: Bool {
        isSent || allowance?.request?.isPending == true
    }

    var canAsk: Bool {
        !isBusy && !trimmed.isEmpty
    }

    private var trimmed: String {
        reason.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func load(_ service: (any WallAdminService)?) async {
        if let found = try? await service?.allowance() {
            (allowance, isSent) = (found, false)
        }
    }

    func ask(_ service: (any WallAdminService)?) async {
        guard canAsk, let service else {
            return
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            try await service.askForWall(reason: trimmed)
            (reason, isSent) = ("", true)
        } catch WallAdminError.refused(let words) {
            error = words
        } catch WallAdminError.failed(let words) {
            error = words
        } catch WallAdminError.offline {
            error = WallAdminError.offline.errorDescription
        } catch WallAdminError.notAvailable {
            error = WallAdminError.notAvailable.errorDescription
        } catch {
            self.error = Self.unclear
        }
        // Read either way: a lost answer may have arrived, and a refusal often means the standing changed.
        await load(service)
    }
}
