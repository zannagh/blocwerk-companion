import SwiftUI

/// "Less ▫▫▫▫▫ More" under the grid.
struct GridLegend: View {
    var body: some View {
        HStack(spacing: 3) {
            Spacer()
            Text("Less").bwFont(.caption).foregroundStyle(.bwTextSecondary)
            ForEach(0...4, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.bwIntensity(level))
                    .frame(width: 10, height: 10)
            }
            Text("More").bwFont(.caption).foregroundStyle(.bwTextSecondary)
        }
        .accessibilityHidden(true)
    }
}
