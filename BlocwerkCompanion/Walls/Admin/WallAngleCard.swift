import SwiftUI

/// "Wall Shape": the fallback angle, as the web's slider, saved when the slider is let go.
struct WallAngleCard: View {
    let angle: Int
    let save: (Int) -> Void

    @State private var value = 0.0

    var body: some View {
        BWCard(title: "Wall Shape") {
            Text("Fallback angle: \(Int(value))° \(WallAngleLabel.text(Int(value)))")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            Slider(value: $value, in: 0...90, step: 1) { editing in
                if !editing, Int(value) != angle {
                    save(Int(value))
                }
            }
            .accessibilityLabel("Fallback angle")
            .accessibilityValue("\(Int(value)) degrees, \(WallAngleLabel.text(Int(value)))")
            Text("Used for every part of the wall that no segment covers. If the whole wall is one plane you only need "
                + "this; add segments on the web when the photo captures planes at different angles.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        .onAppear { value = Double(angle) }
    }
}
