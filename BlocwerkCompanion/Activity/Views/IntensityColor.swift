import SwiftUI

extension Color {
    /// The grid's greens, 0 (none) to 4 (intense), as the web page paints its cells.
    static func bwIntensity(_ level: Int) -> Color {
        switch level {
        case 1: BWDynamicColor(light: 0x9BE9A8, dark: 0x9BE9A8).color
        case 2: BWDynamicColor(light: 0x40C463, dark: 0x40C463).color
        case 3: BWDynamicColor(light: 0x30A14E, dark: 0x30A14E).color
        case 4: BWDynamicColor(light: 0x216E39, dark: 0x216E39).color
        default: BWDynamicColor(light: 0xEBEDF0, dark: 0x2D2D3A).color
        }
    }
}
