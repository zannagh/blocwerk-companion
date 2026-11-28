import Foundation

/// One bucket of a progression chart: its value (nil when the bucket has none), the text of its tooltip and the
/// label under the axis.
struct ChartPoint: Identifiable, Equatable, Sendable {
    let index: Int
    let value: Double?
    let tip: String
    let label: String

    var id: Int { index }
}
