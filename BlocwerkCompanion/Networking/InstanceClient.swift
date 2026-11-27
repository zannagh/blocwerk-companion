import Foundation

/// Talks to one Blocwerk instance. Capture upload will be built on top of this.
protocol InstanceClient: Sendable {
    var baseURL: URL { get }

    func send(path: String, method: String, body: Data?) async throws -> (Data, URLResponse)
}
