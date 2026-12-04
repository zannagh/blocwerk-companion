import SwiftUI

/// One answer of the question: a panel with its old photo, its name and why it may be the one.
struct PanelChoiceTile: View {
    let wallId: UUID
    let place: PanelPlace
    let guess: PanelGuess?
    let hasPhoto: Bool
    let isSelected: Bool
    let select: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                PanelReferenceImage(wallId: wallId, place: place)
                    .aspectRatio(4 / 3, contentMode: .fit)
                HStack(alignment: .firstTextBaseline, spacing: BWSpace.s) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? Color.bwAccent : .bwTextSecondary)
                    Text(place.cell.name)
                        .bwFont(.compactButton)
                        .foregroundStyle(.bwTextHeading)
                        .multilineTextAlignment(.leading)
                        .lineLimit(lines ?? 9, reservesSpace: lines != nil)
                }
                Text(note)
                    .bwFont(.caption)
                    .foregroundStyle(isGuess ? Color.bwAccent : .bwTextSecondary)
                    .lineLimit(lines ?? 9, reservesSpace: lines != nil)
            }
            .padding(BWSpace.m)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay {
                RoundedRectangle(cornerRadius: BWRadius.card)
                    .strokeBorder(isSelected ? Color.bwAccent : .bwBorder, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(place.cell.name). \(note)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// Every tile keeps room for two lines, so neighbours are equally high; large text has a row of its own.
    private var lines: Int? {
        typeSize.isAccessibilitySize ? nil : 2
    }

    private var isGuess: Bool { guess?.cell == place.cell }

    private var note: String {
        if isGuess, let guess {
            return guess.reason.label
        }
        if hasPhoto {
            return "Has a new photo"
        }
        return place.isLive ? "\u{00A0}" : "New panel"
    }
}
