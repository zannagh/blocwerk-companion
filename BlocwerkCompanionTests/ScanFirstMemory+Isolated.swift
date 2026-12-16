import Foundation
@testable import Blocwerk

extension ScanFirstMemory {
    /// A defaults suite of its own: tests never touch the standard defaults.
    static func isolated() -> ScanFirstMemory {
        ScanFirstMemory(defaults: UserDefaults(suiteName: "scanFirst-\(UUID().uuidString)")!)
    }
}

extension ScanFirstCheck {
    /// Answers as the instance would: the reader's walls (nil for no answer) and every wall's 3D status.
    static func answering(walls: [MeWall]?, status: View3DStatus? = .noGeometry) -> ScanFirstCheck {
        ScanFirstCheck(walls: { walls }, status: { _ in status })
    }
}

extension MeWall {
    static func scanFirst(_ id: UUID, role: String? = "Admin") -> MeWall {
        MeWall(id: id, name: "Garage", memberCount: 1, hasPhoto: false, photoSha: nil, role: role, isOwner: true)
    }
}
