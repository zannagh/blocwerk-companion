import RealityKit

/// Runs requests on one session, one batch after the other. The second batch uses what the first one worked out.
struct SessionRunner {
    let session: PhotogrammetrySession

    func run(
        _ requests: [PhotogrammetrySession.Request], progress: (Double) -> Void
    ) async throws -> [PhotogrammetrySession.Result] {
        try session.process(requests: requests)
        var results: [PhotogrammetrySession.Result] = []
        var failure: (any Error)?
        for try await output in session.outputs {
            if Task.isCancelled {
                session.cancel()
            }
            switch output {
            case .requestComplete(_, let result):
                results.append(result)
            case .requestError(_, let error):
                failure = error
            case .requestProgress(_, let fraction):
                progress(fraction)
            case .processingCancelled:
                throw CancellationError()
            case .processingComplete:
                if let failure {
                    throw failure
                }
                return results
            default:
                break
            }
        }
        throw failure ?? CancellationError()
    }
}
