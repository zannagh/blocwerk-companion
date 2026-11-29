import SwiftUI

extension SyncTone {
    var foreground: Color {
        switch self {
        case .ok: .bwSuccessText
        case .info: .bwInfoText
        case .warn: .bwWarningText
        case .error: .bwDangerText
        }
    }

    var background: Color {
        switch self {
        case .ok: .bwSuccessBg
        case .info: .bwInfoBg
        case .warn: .bwWarningBg
        case .error: .bwDangerBg
        }
    }
}
