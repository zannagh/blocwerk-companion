/// What the camera's active format allows. ARKit's 4K format may allow less than the camera can
/// do in other formats; the event log records these at every session start.
struct ExposureLimits: Equatable, Sendable {
    /// Seconds.
    var shortestDuration: Double
    var longestDuration: Double
    var lowestISO: Float
    var highestISO: Float

    /// Generous values for tests and the mock scan.
    static let wide = ExposureLimits(shortestDuration: 1.0 / 20_000, longestDuration: 1.0 / 30, lowestISO: 25, highestISO: 6400)

    func clamped(_ setting: ExposureSetting) -> ExposureSetting {
        ExposureSetting(
            duration: min(max(setting.duration, shortestDuration), longestDuration),
            iso: min(max(setting.iso, lowestISO), highestISO))
    }
}
