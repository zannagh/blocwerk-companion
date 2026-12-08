import Foundation

/// What a runner reported about itself when it last connected.
struct RunnerCapabilities: Decodable, Equatable, Sendable {
    var gpuName: String?
    var vramMb: Int?
    var maxQuality: String?
    var runnerVersion: String?
    var platform: String?
}
