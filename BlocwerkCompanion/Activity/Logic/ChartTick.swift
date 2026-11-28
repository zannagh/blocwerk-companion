import Foundation

/// One labelled value on a chart axis.
struct ChartTick: Equatable, Sendable {
    let value: Double
    let label: String
}
