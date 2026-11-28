import Foundation
import Observation

/// The wall list's state: loading, the cards, or why there are none.
@MainActor
@Observable
final class WallListModel {
    enum State: Equatable {
        case loading
        case loaded([WallSummary])
        case failed(String)
    }

    private(set) var state = State.loading

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Set the address of your Blocwerk instance first.")
            return
        }
        if case .failed = state {
            state = .loading
        }
        do {
            state = .loaded(try await source.wallSummaries())
        } catch is CancellationError {
            return
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    static func message(for error: any Error) -> String {
        if let known = error as? WallDataError {
            return known.errorDescription ?? "The walls could not be loaded."
        }
        if error is DecodingError {
            return "The instance sent walls this app cannot read. Update the app."
        }
        return "The walls could not be loaded. Check your connection and try again."
    }
}
