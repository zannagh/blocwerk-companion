import SwiftUI

/// Where a gallery tile's photo comes from, as the web gallery tells them apart.
enum GallerySource: String, Codable, Hashable, Sendable {
    /// A snapshot uploaded to the gallery; the only kind an admin can delete.
    case uploaded = "Uploaded"
    /// The wall's current photo.
    case wallPhoto = "WallPhoto"
    /// A photo an earlier wall reset retired.
    case resetPhoto = "ResetPhoto"

    /// An unknown source reads as an earlier photo, as the web's label does.
    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = GallerySource(rawValue: raw) ?? .resetPhoto
    }

    /// The web's tile label.
    var label: String {
        switch self {
        case .uploaded: "Snapshot"
        case .wallPhoto: "Current photo"
        case .resetPhoto: "Earlier photo"
        }
    }

    /// The web's badge colour (`.wall-gallery-badge.uploaded|current|historic`).
    var badgeColor: Color {
        switch self {
        case .uploaded: Color(red: 0x1D / 255, green: 0x6F / 255, blue: 0x4A / 255)
        case .wallPhoto: .bwAccent
        case .resetPhoto: Color(red: 0x0F / 255, green: 0x34 / 255, blue: 0x60 / 255)
        }
    }
}
