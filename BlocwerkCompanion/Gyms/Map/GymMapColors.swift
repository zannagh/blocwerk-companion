import SwiftUI

extension BWDynamicColor {
    /// The floor's colour, which a done boulder's dot is also mixed with.
    static let mapFloor = BWDynamicColor(light: 0xFBFAF7, dark: 0x1C1C2B)
}

/// The map's own colours, as the website's `gym-map.css`.
extension ShapeStyle where Self == Color {
    static var bwMapGround: Color { BWDynamicColor(light: 0xE8E5DD, dark: 0x0A0A13).color }
    static var bwMapFloor: Color { BWDynamicColor.mapFloor.color }
    static var bwMapFresh: Color { BWDynamicColor(light: 0xF3B3BE, dark: 0x7A2A3D).color }
    static var bwMapMonth: Color { BWDynamicColor(light: 0xF8DADE, dark: 0x472638).color }
    static var bwMapOlder: Color { BWDynamicColor(light: 0xE9E6DE, dark: 0x2B2B3E).color }
    static var bwMapLine: Color { BWDynamicColor(light: 0x8A8678, dark: 0x74748E).color }
    static var bwMapMats: Color { BWDynamicColor(light: 0xE3EAEE, dark: 0x1F2A36).color }
    static var bwMapMatsEdge: Color { BWDynamicColor(light: 0xBCCAD2, dark: 0x36485A).color }
    static var bwMapClimb: Color {
        BWDynamicColor(light: 0x423028, dark: 0xFFFFFF, lightOpacity: 0.15, darkOpacity: 0.15).color
    }
    static var bwMapClimbEdge: Color {
        BWDynamicColor(light: 0x423028, dark: 0xFFFFFF, lightOpacity: 0.5, darkOpacity: 0.42).color
    }
    static var bwMapStairs: Color { BWDynamicColor(light: 0xF3F1EA, dark: 0x232334).color }
}
