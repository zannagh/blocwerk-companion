import Foundation

/// A chart's value range and the ticks on its axis.
struct ChartScale: Equatable, Sendable {
    let min: Double
    let max: Double
    let ticks: [ChartTick]

    static let empty = ChartScale(min: 0, max: 1, ticks: [])
}

struct ChartTick: Equatable, Sendable {
    let value: Double
    let label: String
}
