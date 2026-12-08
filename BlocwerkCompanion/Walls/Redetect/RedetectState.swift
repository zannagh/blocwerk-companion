import Foundation

/// A re-detect plan as the app polls it (`…/redetect/{plan}`): Running, Ready (with the plan) or Failed (with why).
struct RedetectState: Decodable, Equatable, Sendable {
    let planId: UUID
    let state: String
    let plan: RedetectPlan?
    let message: String?

    var isRunning: Bool {
        state == "Running"
    }
}
