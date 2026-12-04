import Foundation
@testable import Blocwerk

/// Never answers on its own; it notes when it started and when it was stopped.
struct WaitingPanelMatcher: PanelImageMatching {
    let probe = Probe()

    func distances(from photo: URL, to references: [PanelCell: Data]) async throws -> [PanelCell: Double] {
        await probe.started()
        do {
            try await Task.sleep(for: .seconds(60))
        } catch {
            await probe.stopped()
            throw error
        }
        return [:]
    }

    /// What happened to the comparison.
    actor Probe {
        private(set) var isRunning = false
        private(set) var wasStopped = false

        func started() {
            isRunning = true
        }

        func stopped() {
            isRunning = false
            wasStopped = true
        }
    }
}
