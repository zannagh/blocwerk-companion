import Foundation
import Observation

/// One panel's re-detect: starts the plan, polls it until it is ready, holds the answer to each card, applies the
/// accepted ones, or discards the plan. Nothing is written until Apply.
@MainActor
@Observable
final class RedetectModel {
    let wallId: UUID
    let panelId: UUID
    private let client: APIClient
    private let pollEvery: Duration
    private(set) var planId: UUID?
    private(set) var plan: RedetectPlan?
    /// Each card's answer: true accept, false keep; missing while not answered.
    var answers: [String: Bool] = [:]
    private(set) var failure: String?
    private(set) var done: String?
    private(set) var isBusy = false

    init(wallId: UUID, panelId: UUID, client: APIClient, pollEvery: Duration = .seconds(2)) {
        self.wallId = wallId
        self.panelId = panelId
        self.client = client
        self.pollEvery = pollEvery
    }

    var accepted: [String] {
        (plan?.proposals ?? []).filter { answers[$0.key] == true }.map(\.key)
    }

    /// The safe cards not answered yet, which the bulk step accepts.
    var openSafe: [RedetectProposal] {
        (plan?.proposals ?? []).filter { $0.safe && answers[$0.key] == nil }
    }

    func start() async {
        isBusy = true
        defer { isBusy = false }
        do {
            var state = try await client.startRedetect(wallId, panelId: panelId)
            planId = state.planId
            while state.isRunning {
                try await Task.sleep(for: pollEvery)
                state = try await client.redetect(wallId, panelId: panelId, planId: state.planId)
            }
            if let ready = state.plan {
                plan = ready
            } else {
                failure = state.message ?? "Re-detect failed."
            }
        } catch is CancellationError {
            return
        } catch {
            failure = Self.message(for: error)
        }
    }

    func acceptSafe() {
        for proposal in openSafe {
            answers[proposal.key] = true
        }
    }

    func apply() async -> Bool {
        guard let planId, !isBusy else {
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            done = RedetectText.applied(try await client.applyRedetect(wallId, panelId: panelId, planId: planId, accepted: accepted))
            self.planId = nil
            return true
        } catch {
            failure = Self.message(for: error)
            return false
        }
    }

    /// Closing without applying forgets the plan on the instance.
    func discard() async {
        if let planId {
            self.planId = nil
            await client.discardRedetect(wallId, panelId: panelId, planId: planId)
        }
    }

    static func message(for error: any Error) -> String {
        if case APIError.rejected(let message) = error {
            return message
        }
        return "Could not reach the instance. Check your connection and try again."
    }
}
