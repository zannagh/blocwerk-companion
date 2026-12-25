import Foundation

/// The pixel size of a panel's photo (`GET …/look-over/panel-size?panelId=`).
struct LookOverPanelSize: Decodable, Equatable, Sendable {
    let width: Double
    let height: Double
}
