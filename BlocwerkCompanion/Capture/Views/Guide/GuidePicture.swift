import SwiftUI

/// The drawing of one page of the guide.
struct GuidePicture: View {
    let picture: ScanGuide.Picture

    var body: some View {
        Group {
            switch picture {
            case .farPass: FarPassDrawing()
            case .strips: StripsDrawing()
            case .special: SpecialAreasDrawing()
            case .closing: FarPassDrawing(closing: true)
            case .sideways: SidewaysDrawing()
            }
        }
        .frame(height: 140)
        .padding(BWSpace.l)
        .background(Color.bwBgSurfaceAlt, in: .rect(cornerRadius: 12))
    }
}
