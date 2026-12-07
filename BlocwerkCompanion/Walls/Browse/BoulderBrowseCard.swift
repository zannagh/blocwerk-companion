import SwiftUI

/// One card of the browser, as the web's: icon, label and how many families it holds, in its shape. A card with none
/// is greyed out, says "None yet" and cannot be opened, as on the web (All always can).
struct BoulderBrowseCard: View {
    let label: String
    let icon: String
    let count: Int
    var shape = BoulderBrowseCardShape.tile
    var alwaysOpens = false
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            content
                .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
                .background { BoulderBrowseCardBackground(shape: shape) }
                .clipShape(.rect(cornerRadius: radius))
                .overlay { border }
                .shadow(color: shadowColor, radius: isEmpty ? 0 : 6, y: 3)
                .opacity(isEmpty ? 0.5 : 1)
                .grayscale(isEmpty ? 1 : 0)
        }
        .buttonStyle(.plain)
        .disabled(isEmpty)
        .accessibilityLabel("\(label), \(isEmpty ? "none yet" : "\(count) boulders")")
    }

    @ViewBuilder
    private var content: some View {
        switch shape {
        case .hero:
            VStack(spacing: BWSpace.m) {
                iconBadge
                labelText
                countText
                    .padding(.horizontal, BWSpace.l)
                    .padding(.vertical, 2)
                    .background(.white.opacity(0.2), in: .capsule)
            }
            .frame(minHeight: 156)
            .padding(.horizontal, BWSpace.xxl)
        case .tall:
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                iconBadge
                Spacer(minLength: 0)
                labelText
                countText
            }
            .padding(BWSpace.xxl)
            .aspectRatio(4 / 5, contentMode: .fit)
        case .mine, .tile:
            HStack(spacing: BWSpace.l) {
                iconBadge
                VStack(alignment: .leading, spacing: 2) {
                    labelText
                    countText
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, BWSpace.m)
            .frame(minHeight: shape.isLanding ? 72 : 64)
        }
    }

    private var iconBadge: some View {
        let size = shape.iconSize
        return BrowseIconImage(name: icon, size: size * 0.5)
            .foregroundStyle(iconColor)
            .frame(width: size, height: size)
            .background(iconBackground, in: .rect(cornerRadius: isTall ? BWRadius.lg : size / 2))
    }

    private var labelText: some View {
        Text(label)
            .bwFont(BWTextStyle(face: shape.isLanding ? .bricolage : .manrope, size: labelSize, weight: 700, relativeTo: .headline))
            .foregroundStyle(isHero ? Color.bwOnAccent : .bwTextHeading)
            .lineLimit(isTall ? 2 : 1)
            .minimumScaleFactor(0.8)
            .multilineTextAlignment(isCentered ? .center : .leading)
    }

    private var countText: some View {
        Text(isEmpty ? "None yet" : "\(count)")
            .bwFont(countStyle)
            .foregroundStyle(countColor)
            .monospacedDigit()
    }

    private var border: some View {
        RoundedRectangle(cornerRadius: radius)
            .strokeBorder(isHero ? Color.clear : shape.isLanding ? shape.tone.mix(with: .bwBorderLight, by: 0.76) : .bwBorderLight)
    }

    private var isEmpty: Bool {
        count == 0 && !alwaysOpens
    }

    private var isHero: Bool {
        if case .hero = shape {
            return true
        }
        return false
    }

    private var isTall: Bool {
        if case .tall = shape {
            return true
        }
        return false
    }

    private var isCentered: Bool {
        isHero
    }

    private var radius: CGFloat {
        shape.isLanding ? BWRadius.lg : BWRadius.md
    }

    private var labelSize: CGFloat {
        switch shape {
        case .hero: 20.8
        case .tall: 17.9
        case .mine, .tile: 16
        }
    }

    private var countStyle: BWTextStyle {
        switch shape {
        case .hero: BWTextStyle(face: .manrope, size: 14.4, weight: 700, relativeTo: .subheadline)
        case .tall where !isEmpty: BWTextStyle(face: .bricolage, size: 27.2, weight: 800, relativeTo: .title2)
        case .tall: BWTextStyle(face: .manrope, size: 13.6, weight: 600, relativeTo: .footnote)
        case .mine: BWTextStyle(face: .manrope, size: 13.1, weight: isEmpty ? 400 : 700, relativeTo: .footnote)
        case .tile: BWTextStyle(face: .manrope, size: 13.1, weight: 400, relativeTo: .footnote)
        }
    }

    private var countColor: Color {
        switch shape {
        case .hero: .bwOnAccent
        case .tall, .mine: isEmpty ? .bwTextSecondary : shape.tone
        case .tile: .bwTextSecondary
        }
    }

    private var iconColor: Color {
        if isHero {
            return .bwOnAccent
        }
        return isEmpty ? .bwTextSecondary : shape.tone
    }

    private var iconBackground: Color {
        switch shape {
        case .hero: .white.opacity(0.2)
        case .tall, .mine: shape.tone.opacity(0.17)
        case .tile: isEmpty ? .bwBorderLight : .bwAccentSoft
        }
    }

    private var shadowColor: Color {
        isHero ? Color.bwAccent.opacity(0.35) : .black.opacity(0.06)
    }
}
