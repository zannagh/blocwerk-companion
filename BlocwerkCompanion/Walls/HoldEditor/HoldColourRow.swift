import SwiftUI

/// The picked hold's colour on its card: a proposed one is kept with one press, or another one chosen. "Keep" is at the
/// trailing edge and, with only the actions below, at the same place for every hold.
struct HoldColourRow: View {
    let hold: EditedHold
    let session: HoldEditorSession
    let isLargeText: Bool

    var body: some View {
        if isLargeText {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                title
                HStack(spacing: BWSpace.m) {
                    menu
                    keep
                }
            }
        } else {
            HStack(spacing: BWSpace.m) {
                title
                menu
                keep
            }
        }
    }

    private var title: some View {
        HStack(spacing: BWSpace.s) {
            Circle()
                .fill(HoldPalette.fill(hold.color, alpha: 1))
                .frame(width: 16, height: 16)
                .overlay { Circle().strokeBorder(.bwBorder) }
                .accessibilityHidden(true)
            Text(hold.colorStillProposed ? "Suggested:" : "Colour:").bwFont(.secondary).foregroundStyle(.bwText).lineLimit(1)
        }
    }

    /// Buttons, not a picker: choosing the colour that is proposed has to count too.
    private var menu: some View {
        Menu {
            ForEach(choices, id: \.self) { key in
                Button {
                    session.answerColour(hold.id, isCurrent(key) ? hold.color : key)
                } label: {
                    if isCurrent(key) {
                        Label(HoldPalette.displayName(key), systemImage: "checkmark")
                    } else {
                        Text(HoldPalette.displayName(key))
                    }
                }
            }
        } label: {
            HStack(spacing: BWSpace.xs) {
                Text(HoldPalette.displayName(hold.color)).lineLimit(1).minimumScaleFactor(0.6)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .bwFont(.compactButton)
            .foregroundStyle(.bwTextHeading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .accessibilityLabel("Colour of this hold")
        .accessibilityValue(HoldPalette.displayName(hold.color))
    }

    @ViewBuilder
    private var keep: some View {
        if hold.colorStillProposed {
            Button("Keep") { session.answerColour(hold.id, hold.color) }
                .buttonStyle(HoldCardButtonStyle())
                // As wide as its word, whatever the colour is called.
                .fixedSize()
                .accessibilityLabel("Keep proposed colour")
        }
    }

    /// "No colour", then what the hold's material comes in: wood in its tones, everything else in the paints.
    private var choices: [String?] {
        [nil] + HoldPalette.all.map(\.key).filter { HoldPalette.isWood($0) == (hold.material == "Wood") }
    }

    private func isCurrent(_ key: String?) -> Bool {
        key == hold.color?.lowercased()
    }
}
