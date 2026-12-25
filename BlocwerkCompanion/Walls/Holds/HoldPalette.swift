import SwiftUI

/// The hold paint colours, as the server's `HoldPalette` lists them.
enum HoldPalette {
    static let all: [HoldColor] = [
        HoldColor(key: "yellow", displayName: "Yellow", hex: 0xE6C800, strokeHex: 0xC6A700),
        HoldColor(key: "red", displayName: "Red", hex: 0xCC3333, strokeHex: 0xB71C1C),
        HoldColor(key: "pink", displayName: "Pink", hex: 0xE05590, strokeHex: 0xAD1457),
        HoldColor(key: "salmon", displayName: "Salmon", hex: 0xF08A70, strokeHex: 0xC1543C),
        HoldColor(key: "orange", displayName: "Orange", hex: 0xDD8800, strokeHex: 0xE65100),
        HoldColor(key: "blue", displayName: "Blue", hex: 0x3366DD, strokeHex: 0x0D47A1),
        HoldColor(key: "green", displayName: "Green", hex: 0x33AA44, strokeHex: 0x1B5E20),
        HoldColor(key: "purple", displayName: "Purple", hex: 0x8833BB, strokeHex: 0x4A148C),
        HoldColor(key: "white", displayName: "White", hex: 0xEEEEEE, strokeHex: 0xBDBDBD),
        HoldColor(key: "gray", displayName: "Grey", hex: 0x9AA0A6, strokeHex: 0x5F6368),
        HoldColor(key: "black", displayName: "Black", hex: 0x444444, strokeHex: 0x212121),
        HoldColor(key: "wood-light", displayName: "Light wood", hex: 0xD2A679, strokeHex: 0xA97C50),
        HoldColor(key: "wood-medium", displayName: "Medium wood", hex: 0xA0703C, strokeHex: 0x7A5228),
        HoldColor(key: "wood-dark", displayName: "Dark wood", hex: 0x6B4423, strokeHex: 0x452B14),
    ]

    static let unknown = HoldColor(key: "none", displayName: "No colour", hex: 0xE94560, strokeHex: 0xC62828)

    static func color(_ key: String?) -> HoldColor {
        guard let key else {
            return unknown
        }
        return all.first { $0.key.caseInsensitiveCompare(key) == .orderedSame } ?? unknown
    }

    /// One of wood's own tones.
    static func isWood(_ key: String?) -> Bool {
        color(key).key.hasPrefix("wood")
    }

    static func displayName(_ key: String?) -> String {
        color(key).displayName
    }

    /// A context hold's fill: its paint, a little fainter without one.
    static func fill(_ key: String?, alpha: Double = 0.45) -> Color {
        let color = color(key)
        return rgb(color.hex, opacity: color == unknown ? alpha * 0.78 : alpha)
    }

    static func stroke(_ key: String?) -> Color {
        rgb(color(key).strokeHex)
    }

    static func rgb(_ hex: UInt32, opacity: Double = 1) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity)
    }
}
