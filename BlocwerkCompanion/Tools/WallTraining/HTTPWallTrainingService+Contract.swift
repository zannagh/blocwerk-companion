import Foundation

/// What the instance says it serves.
extension HTTPWallTrainingService {
    /// The contract version that added a label's pull direction and squeeze axis.
    static let arrowsSince = ContractVersion(major: 1, minor: 12)

    func canArrow() async -> Bool {
        await serves(Self.arrowsSince)
    }

    /// False also where it cannot be asked: nothing is offered then.
    func serves(_ version: ContractVersion) async -> Bool {
        guard let data = try? await send(ServerContractCheck.path, method: "GET"),
              let served = try? JSONDecoder().decode(ServedContract.self, from: data)
        else {
            return false
        }
        return served.current >= version
    }
}
