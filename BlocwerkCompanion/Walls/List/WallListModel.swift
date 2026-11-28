import Foundation
import Observation

/// The wall list: loads the cards from the source and says why when it cannot.
@MainActor
@Observable
final class WallListModel {
    private(set) var state = WallListState.loading
    /// The source the shown cards came from; another one (an instance switch) starts from "Loading..." again.
    private var shownIdentity: String?

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see your walls.")
            return
        }
        if case .failed = state {
            state = .loading
        } else if shownIdentity != source.cacheIdentity {
            state = .loading
        }
        shownIdentity = source.cacheIdentity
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
