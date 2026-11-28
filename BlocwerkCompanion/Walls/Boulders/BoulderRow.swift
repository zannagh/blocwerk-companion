import SwiftUI

/// One boulder of the wall view's list, as the web app's boulder card: name and badges, holds and setter, rating;
/// on the right the reader's marks, the variants and the grade.
struct BoulderRow: View {
    let boulder: BouldersDocumentBoulder
    let family: BoulderFamily?
    let mine: MineMarks
    /// A hold of the boulder changed at a wall update (`boulder-meta`).
    var needsReview = false

    var body: some View {
        HStack(spacing: BWSpace.l) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                HStack(spacing: BWSpace.s) {
                    Text(boulder.name)
                        .bwFont(.itemName)
                        .foregroundStyle(.bwTextHeading)
                        .multilineTextAlignment(.leading)
                    if boulder.isDraft {
                        BWBadge(text: "draft")
                    }
                    if boulder.isHistoric {
                        BWBadge(text: "historic", kind: .info)
                    }
                    if needsReview {
                        BWBadge(text: "needs review", kind: .warning)
                            .accessibilityHint("A hold on this boulder changed — check the boulder still works")
                    }
                }
                Text("\(boulder.holds.count) holds · by \(boulder.setBy)")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if boulder.stats.ratingCount > 0 {
                    HStack(spacing: BWSpace.xs) {
                        StarRating(value: boulder.stats.ratingAverage ?? 0, size: 12)
                        Text("\(boulder.stats.ratingCount)")
                            .bwFont(.caption)
                            .foregroundStyle(.bwTextSecondary)
                    }
                }
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.vertical, 14)
        .padding(.horizontal, BWSpace.xxl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorderLight) }
        .bwShadow(.sm)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var trailing: some View {
        HStack(spacing: BWSpace.s) {
            if mine.isFavourite(boulder.id) {
                Text("★").foregroundStyle(.bwStarGold).accessibilityLabel("Favorite")
            }
            BoulderMarkIcon(boulderId: boulder.id, mine: mine, showsAttempts: true)
            if let family, family.variantCount > 0 {
                Text("+\(family.variantCount)")
                    .bwFont(.chip)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.vertical, BWSpace.xxs)
                    .padding(.horizontal, BWSpace.s)
                    .overlay { Capsule().strokeBorder(.bwBorder) }
                    .accessibilityLabel(family.variantCount == 1 ? "1 variant" : "\(family.variantCount) variants")
            }
            if let grade = family?.gradeRange ?? boulder.grade, !grade.isEmpty {
                BWGradePill(grade: grade)
            }
        }
    }
}
