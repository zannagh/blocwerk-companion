import SwiftUI

/// One boulder of the wall view's list, as the web app's boulder card: name and badges, holds and setter, rating;
/// on the right Restore (an archived boulder, for who may edit it), the reader's marks, the variants and the grade.
/// The card opens the boulder; Restore sits between its two halves so a tap on it does not open the boulder too. To
/// VoiceOver the card is one element (the left half, saying the right half too), with Restore as an action.
struct BoulderRow: View {
    let boulder: BouldersDocumentBoulder
    let route: WallRoute
    let family: BoulderFamily?
    let mine: MineMarks
    /// A hold of the boulder changed at a wall update (`boulder-meta`).
    var needsReview = false
    /// Takes the boulder out of the archive; nil when the reader may not.
    var restore: (() -> Void)?
    /// A restore of this boulder is on its way.
    var isRestoring = false
    /// The disputed grades of the list.
    var marks = GradeMarks()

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
            .accessibilityValue(trailingSummary)
            .accessibilityActions {
                if let restore {
                    Button("Restore from archive", action: restore)
                }
            }
            if let restore {
                Button("Restore", action: restore)
                    .bwFont(BWTextStyle(face: .manrope, size: 11.5, weight: 600, relativeTo: .caption1))
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.vertical, BWSpace.xs)
                    .padding(.horizontal, BWSpace.l)
                    .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.sm))
                    .overlay { RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(.bwBorder) }
                    .buttonStyle(.plain)
                    .disabled(isRestoring)
                    .opacity(isRestoring ? 0.5 : 1)
                    .accessibilityHidden(true)
            }
            NavigationLink(value: route) {
                trailing
                    .padding(.vertical, 14)
                    .padding(.trailing, BWSpace.xxl)
                    .frame(maxHeight: .infinity)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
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
                if let family {
                    CircuitBadge(family: family)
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

    /// What the right half shows, for VoiceOver: the favourite, the reader's result, the variants and the grade.
    private var trailingSummary: String {
        var parts: [String] = []
        if mine.isFavourite(boulder.id) {
            parts.append("Favourite")
        }
        if mine.isFlashed(boulder.id) {
            parts.append("Flashed")
        } else if mine.isSent(boulder.id) {
            parts.append("Sent")
        } else if let attempts = mine.tick(for: boulder.id)?.attempts, attempts > 0 {
            parts.append("\(attempts) attempts")
        }
        if let family, family.variantCount > 0 {
            parts.append(family.variantCount == 1 ? "1 variant" : "\(family.variantCount) variants")
        }
        if let grade, !grade.isEmpty {
            parts.append(mark?.spoken ?? "grade \(grade)")
        }
        return parts.joined(separator: ", ")
    }

    private var grade: String? {
        family?.gradeRange ?? boulder.grade
    }

    /// A row is marked when its boulder or a variant it stands for is disputed.
    private var mark: GradeMark? {
        marks.on(grade, boulder: boulder.id, lapGrades: boulder.lapGrades, variants: family?.variantIds ?? [])
    }

    private var trailing: some View {
        HStack(spacing: BWSpace.s) {
            if mine.isFavourite(boulder.id) {
                Text("★").foregroundStyle(.bwStarGold).accessibilityLabel("Favourite")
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
                    .disputeMark(mark)
            }
        }
    }
}
