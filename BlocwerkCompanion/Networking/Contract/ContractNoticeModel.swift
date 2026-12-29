import Foundation
import Observation

/// The active instance's standing, and what is still to be told about it: each message until the reader closed it,
/// then not again for that instance in this launch.
@MainActor
@Observable
final class ContractNoticeModel {
    private(set) var standing: ContractStanding?
    /// What the active instance said it serves; nil until it has.
    private(set) var served: ServedContract?
    private var told: Set<String> = []

    @ObservationIgnored private let check: ServerContractCheck
    private var instance: URL?
    @ObservationIgnored private var checking: URL?

    init(check: ServerContractCheck = ServerContractCheck()) {
        self.check = check
    }

    var notice: ContractStanding? {
        guard let standing, standing != .compatible, let key = key(standing), !told.contains(key) else {
            return nil
        }
        return standing
    }

    func refresh(_ active: URL?) async {
        if active != instance {
            instance = active
            standing = nil
            served = nil
        }
        // Several refused requests arrive together: the check already running answers them all.
        guard let active, checking != active else {
            return
        }
        checking = active
        let answer = await check.served(by: active)
        if checking == active {
            checking = nil
        }
        if let answer, active == instance {
            served = answer
            standing = .of(app: check.app, served: answer)
        }
    }

    func dismiss() {
        if let standing, let key = key(standing) {
            told.insert(key)
        }
    }

    private func key(_ standing: ContractStanding) -> String? {
        instance.map { "\(standing) \($0.absoluteString)" }
    }
}
