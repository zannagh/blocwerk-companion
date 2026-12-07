import SwiftUI

/// One boulder of the wall view's list, as the web app's boulder card: name and badges, holds and setter, rating;
/// on the right Restore (an archived boulder, for who may edit it), the reader's marks, the variants and the grade.
/// The card opens the boulder; Restore sits between its two halves so a tap on it does not open the boulder too.
struct BoulderRow: View {
    let boulder: BouldersDocumentBoulder
    let route: WallRoute
    let family: BoulderFamily?
    let mine: MineMarks
    /// A hold of the boulder changed at a wall update (`boulder-meta`).
    var needsReview = false
    /// Takes the boulder out of the archive; nil when the reader may not.
    var restore: (() -> Void)?

    var body: some View {
        HStack(spacing: BWSpace.s) {
            NavigationLink(value: route) {
                HStack(spacing: 0) {
                    leading
                    Spacer(minLength: BWSpace.s)
                }
                .padding(.vertical, 14)
                .padding(.leading, BWSpace.xxl)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            if let restore {
                Button("Restore", action: restore)
                    .bwFont(BWTextStyle(face: .manrope, size: 11.5, weight: 600, relativeTo: .caption1))
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.vertical, BWSpace.xs)
                    .padding(.horizontal, BWSpace.l)
                    .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.sm))
                    .overlay { RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(.bwBorder) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Restore \(boulder.name) from archive")
            }
            NavigationLink(value: route) {
                trailing
                    .padding(.vertical, 14)
                    .padding(.trailing, BWSpace.xxl)
                    .frame(maxHeight: .infinity)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorderLight) }
        .bwShadow(.sm)
    }

    private var leading: some View {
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
    }

    private var grade: String? {
        family?.gradeRange ?? boulder.grade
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
            if let grade, !grade.isEmpty {
                BWGradePill(grade: grade)
            }
        }
    }
}
