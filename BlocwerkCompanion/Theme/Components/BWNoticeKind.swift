import SwiftUI

enum BWNoticeKind {
    case accent
    case info
    case success
    case warning
    case danger

    var foreground: Color {
        switch self {
        case .accent: .bwAccent
        case .info: .bwInfoText
        case .success: .bwSuccessText
        case .warning: .bwWarningText
        case .danger: .bwDangerText
        }
    }

    var background: Color {
        switch self {
        case .accent: .bwAccentSoft
        case .info: .bwInfoBg
        case .success: .bwSuccessBg
        case .warning: .bwWarningBg
        case .danger: .bwDangerBg
        }
    }
}
