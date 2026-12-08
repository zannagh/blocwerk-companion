import Foundation

/// A waiting or running GPU job of the wall (the server's `GpuJobInfo`).
struct RunnerJob: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let quality: String
    let status: String
    let progress: Double
    let stage: String?
    let attempts: Int
    let createdAt: Date
    let runnerName: String?
    /// `splat` or `textures`.
    let kind: String
}
