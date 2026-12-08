import Foundation

/// A boulder on a hold the crop cuts off; it becomes historic.
struct PanelCropBoulder: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let grade: String?
    let isActive: Bool
}
