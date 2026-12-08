import Foundation

/// A panel photo's size in pixels (`GET …/look-over/panel-size`).
struct LookOverPanelSize: Decodable, Equatable, Sendable {
    let width: Int
    let height: Int
}
