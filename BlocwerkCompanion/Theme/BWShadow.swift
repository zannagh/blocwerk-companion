import SwiftUI

/// The web app's elevation steps. SwiftUI's radius is about half of the CSS blur.
enum BWShadow {
    case sm
    case md
    case lg

    var radius: CGFloat {
        switch self {
        case .sm: 1
        case .md: 4
        case .lg: 8
        }
    }

    var offset: CGFloat {
        switch self {
        case .sm: 1
        case .md: 2
        case .lg: 4
        }
    }

    var color: Color {
        let opacity: (light: Double, dark: Double) = switch self {
        case .sm: (0.05, 0.30)
        case .md: (0.08, 0.42)
        case .lg: (0.14, 0.58)
        }
        return BWDynamicColor(
            light: 0x1E140A, dark: 0x000000,
            lightOpacity: opacity.light, darkOpacity: opacity.dark).color
    }
}

extension View {
    func bwShadow(_ shadow: BWShadow) -> some View {
        // Composited first, so the box casts the shadow and not each text inside it.
        compositingGroup()
            .shadow(color: shadow.color, radius: shadow.radius, y: shadow.offset)
    }
}
