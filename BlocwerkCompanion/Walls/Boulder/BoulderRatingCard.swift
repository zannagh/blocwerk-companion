import SwiftUI

/// The boulder's average rating and its ascents across the wall, with the reader's own rating below.
struct BoulderRatingCard<Mine: View>: View {
    let stats: BouldersDocumentStats
    @ViewBuilder var mine: Mine

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                if stats.ratingCount > 0, let average = stats.ratingAverage {
                    StarRating(value: average, size: 20)
                    Text(String(format: "%.1f", average)).bwFont(.button).foregroundStyle(.bwTextHeading)
                    Text("(\(stats.ratingCount) rating\(stats.ratingCount == 1 ? "" : "s"))")
                        .bwFont(.small).foregroundStyle(.bwTextSecondary)
                } else {
                    Text("No ratings yet").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            Text("\(stats.ascents) ascent\(stats.ascents == 1 ? "" : "s")")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            mine
        }
        .padding(BWSpace.xxl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.lg))
    }
}

extension BoulderRatingCard where Mine == EmptyView {
    init(stats: BouldersDocumentStats) {
        self.init(stats: stats) { EmptyView() }
    }
}
