import SwiftUI

/// The web app's colour tokens (`--bg-surface` is `bwBgSurface`), light and dark.
extension ShapeStyle where Self == Color {
    static var bwBg: Color { BWDynamicColor(light: 0xF5F4F1, dark: 0x0F0F18).color }
    static var bwBgSurface: Color { BWDynamicColor(light: 0xFFFFFF, dark: 0x1A1A28).color }
    static var bwBgSurfaceAlt: Color { BWDynamicColor(light: 0xF8F7F4, dark: 0x22222F).color }
    static var bwText: Color { BWDynamicColor(light: 0x2B2B33, dark: 0xE5E3DD).color }
    static var bwTextSecondary: Color { BWDynamicColor(light: 0x666672, dark: 0x96939D).color }
    static var bwTextHeading: Color { BWDynamicColor(light: 0x16162A, dark: 0xF4F2EC).color }
    static var bwAccent: Color { BWDynamicColor(light: 0xCF2C49, dark: 0xFF5A75).color }
    static var bwAccentPressed: Color { BWDynamicColor(light: 0xB8223C, dark: 0xFF7288).color }
    /// The accent as a fill under white letters: in dark a deeper coral, which holds 4.5:1; `bwAccent` stays for text and lines.
    static var bwAccentFill: Color { BWAccent.fill.color }
    static var bwAccentFillPressed: Color { BWAccent.fillPressed.color }
    static var bwOnAccent: Color { .white }
    static var bwAccentSoft: Color {
        BWDynamicColor(light: 0xCF2C49, dark: 0xFF5A75, lightOpacity: 0.12, darkOpacity: 0.14).color
    }
    static var bwSecondaryTint: Color { BWDynamicColor(light: 0x0F3460, dark: 0x6EA3FF).color }
    /// Letters on `bwSecondaryTint`, which is a light blue in dark.
    static var bwOnSecondaryTint: Color { BWDynamicColor(light: 0xFFFFFF, dark: 0x0F0F18).color }
    static var bwBorder: Color { BWDynamicColor(light: 0xE3E0D9, dark: 0x2F2F42).color }
    static var bwBorderLight: Color { BWDynamicColor(light: 0xECEBE4, dark: 0x28283A).color }
    static var bwTopBarBg: Color { BWDynamicColor(light: 0x16162A, dark: 0x0A0A15).color }
    static var bwNavBg: Color { BWDynamicColor(light: 0xFFFFFF, dark: 0x14141F).color }
    static var bwNavBorder: Color { BWDynamicColor(light: 0xECEBE4, dark: 0x262637).color }
    static var bwInputBg: Color { BWDynamicColor(light: 0xFFFFFF, dark: 0x22222F).color }
    static var bwWarningBg: Color { BWDynamicColor(light: 0xFFF3E0, dark: 0x3D2E1A).color }
    static var bwWarningText: Color { BWDynamicColor(light: 0xB33F00, dark: 0xFFB74D).color }
    static var bwSuccessBg: Color { BWDynamicColor(light: 0xE8F5E9, dark: 0x1A3D1A).color }
    static var bwSuccessText: Color { BWDynamicColor(light: 0x2E7D32, dark: 0x81C784).color }
    static var bwInfoBg: Color { BWDynamicColor(light: 0xE3F2FD, dark: 0x1A2A3D).color }
    static var bwInfoText: Color { BWDynamicColor(light: 0x0D47A1, dark: 0x64B5F6).color }
    static var bwDangerBg: Color { BWDynamicColor(light: 0xFFEBEE, dark: 0x3D1A1A).color }
    static var bwDangerText: Color { BWDynamicColor(light: 0xC62828, dark: 0xEF9A9A).color }
    static var bwStarGold: Color { BWDynamicColor(light: 0xA87400, dark: 0xF5B301).color }
    static var bwStepDone: Color { BWDynamicColor(light: 0x1F8F48, dark: 0x3DDC84).color }
    static var bwStarOff: Color { BWDynamicColor(light: 0x8A8578, dark: 0x6F6C82).color }
    static var bwLabelTry: Color { BWDynamicColor(light: 0x9A5B00, dark: 0xFF9800).color }
    static var bwLabelSend: Color { BWDynamicColor(light: 0x2E7D32, dark: 0x4CAF50).color }
    static var bwLabelFlash: Color { BWDynamicColor(light: 0xBF360C, dark: 0xFF5722).color }
}

/// The accent as a fill under white letters, with its values in the open so that a test can measure them.
enum BWAccent {
    static let fill = BWDynamicColor(light: 0xCF2C49, dark: 0xD43250)
    static let fillPressed = BWDynamicColor(light: 0xB8223C, dark: 0xB82A44)
}
