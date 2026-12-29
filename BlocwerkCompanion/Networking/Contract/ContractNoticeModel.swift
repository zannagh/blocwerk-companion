import Foundation
import Observation

/// What to tell the reader about the active instance's version: each message once per instance and launch.
@MainActor
@Observable
final class ContractNoticeModel {
    private(set) var notice: ContractStanding?

    @ObservationIgnored private let check: ServerContractCheck
    @ObservationIgnored private var instance: URL?
    @ObservationIgnored private var told: Set<String> = []

    init(check: ServerContractCheck = ServerContractCheck()) {
        self.check = check
    }

    func refresh(_ active: URL?) async {
        if active != instance {
            instance = active
            notice = nil
        }
        guard let active, let standing = await check.standing(of: active), active == instance else {
            return
        }
        guard standing != .compatible else {
            notice = nil
            return
        }
        if told.insert("\(standing) \(active.absoluteString)").inserted {
            notice = standing
        }
    }

    func dismiss() {
        notice = nil
    }
}
