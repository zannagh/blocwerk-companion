import Foundation

/// The active energy of a bouldering session, as written to Health with its workout. MET values: the 2024 Adult
/// Compendium of Physical Activities (Herrmann et al., Journal of Sport and Health Science, 2024), "rock climbing,
/// free boulder", 8.8 MET, for the time on the wall, taken as 40 s per attempt; 1.8 MET for the rest of the session.
/// Apple's Active Energy leaves out resting energy, so 1 MET over the whole session is taken off.
/// kcal = MET × kg × hours.
enum ClimbingEnergyEstimate {
    static let boulderingMET = 8.8
    static let betweenMET = 1.8
    static let restingMET = 1.0
    static let secondsPerAttempt: TimeInterval = 40

    /// The time on the wall never exceeds the session.
    static func kilocalories(attempts: Int, session: TimeInterval, kilograms: Double) -> Double {
        let length = max(0, session)
        let onTheWall = min(Double(max(0, attempts)) * secondsPerAttempt, length)
        let metSeconds = boulderingMET * onTheWall + betweenMET * (length - onTheWall) - restingMET * length
        return metSeconds / 3600 * kilograms
    }

    /// The higher of what was logged and what the climber entered; a skipped question keeps what was logged.
    static func attempts(logged: Int, entered: Int?) -> Int {
        max(logged, entered ?? logged)
    }
}
