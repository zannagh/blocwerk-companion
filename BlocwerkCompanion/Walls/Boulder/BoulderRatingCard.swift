import SwiftUI

/// The boulder's average rating and, on a wall, its ascents, with the reader's own rating below.
struct BoulderRatingCard<Mine: View>: View {
    let average: Double?
    let count: Int
    /// Nil where the instance counts none (a gym's boulder).
    var ascents: Int?
    let mine: Mine

    init(stats: BouldersDocumentStats, @ViewBuilder mine: () -> Mine) {
        self.init(average: stats.ratingAverage, count: stats.ratingCount, ascents: stats.ascents, mine: mine)
    }

    init(average: Double?, count: Int, ascents: Int? = nil, @ViewBuilder mine: () -> Mine) {
        self.average = average
        self.count = count
        self.ascents = ascents
        self.mine = mine()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                if count > 0, let average {
                    StarRating(value: average, size: 20)
                    Text(String(format: "%.1f", average)).bwFont(.button).foregroundStyle(.bwTextHeading)
                    Text("(\(count) rating\(count == 1 ? "" : "s"))")
                        .bwFont(.small).foregroundStyle(.bwTextSecondary)
                } else {
                    Text("No ratings yet").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            if let ascents {
                Text("\(ascents) ascent\(ascents == 1 ? "" : "s")")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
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
