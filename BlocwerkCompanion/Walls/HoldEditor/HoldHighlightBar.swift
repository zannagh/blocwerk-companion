import SwiftUI

/// While a highlight is on, over the photo: its end, its chips (only this one, or all
/// again), and the walk from one bright hold to the next.
struct HoldHighlightBar: View {
    let session: HoldEditorSession

    private static let plate = Color(red: 18 / 255, green: 18 / 255, blue: 30 / 255).opacity(0.9)

    var body: some View {
        let highlighted = session.highlighted
        return VStack(spacing: BWSpace.s) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BWSpace.s) {
                    stop
                    if let highlight = highlighted {
                        ForEach(highlight.chips.filter { $0.count > 0 }, id: \.key) { chip($0, of: highlight) }
                    }
                }
                .padding(.horizontal, BWSpace.m)
            }
            if let highlight = highlighted, highlight.pending == nil, let legend = highlight.legend {
                Text(legend).bwFont(.small).foregroundStyle(.white).multilineTextAlignment(.center)
                    .padding(.horizontal, BWSpace.m).padding(.vertical, BWSpace.xxs)
                    .background(Self.plate, in: .rect(cornerRadius: BWRadius.card))
                    .padding(.horizontal, BWSpace.m)
            }
            walk.padding(.horizontal, BWSpace.m)
        }
        .padding(.top, BWSpace.m)
        // The photo is small on an iPhone: larger letters would cover it.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private var stop: some View {
        Button { session.highlight.stop() } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Self.plate, in: .circle)
                .overlay { Circle().strokeBorder(.white.opacity(0.28), lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stop highlighting")
    }

    private func chip(_ chip: HighlightChip, of highlight: EditorHighlight) -> some View {
        let count = chip.count
        let isOnly = session.highlight.only == chip.key
        return Button { session.highlight.choose(chip.key, of: highlight.key) } label: {
            HStack(spacing: BWSpace.s) {
                HighlightSignView(look: chip.look)
                Text(chip.name).bwFont(.secondary).fontWeight(.semibold)
                // Apart from the chip's name, which can be a number too.
                Text("\(count)").bwFont(.secondary).fontWeight(.medium).monospacedDigit()
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(isOnly ? Color.black.opacity(0.12) : .white.opacity(0.2), in: .capsule)
            }
            .lineLimit(1)
            .foregroundStyle(isOnly ? Color.black : .white)
            .padding(.horizontal, BWSpace.m)
            .frame(minHeight: 44)
            .background(isOnly ? Color.white : Self.plate, in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.28), lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(chip.word.prefix(1).uppercased() + chip.word.dropFirst()), \(count == 1 ? "1 hold" : "\(count) holds")")
        .accessibilityHint(isOnly ? "Shows all \(highlight.name.lowercased()) again" : "Shows only these")
        .accessibilityAddTraits(isOnly ? .isSelected : [])
    }

    private var walk: some View {
        let lines = session.walkLines
        return HStack(spacing: BWSpace.xs) {
            step("Previous hold", "chevron.left", -1)
            VStack(spacing: 0) {
                Text(lines.first).bwFont(.secondary).fontWeight(.bold).monospacedDigit().foregroundStyle(.bwTextHeading)
                Text(lines.second).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            step("Next hold", "chevron.right", 1)
        }
        .padding(BWSpace.xs)
        .frame(maxWidth: 470)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
    }

    /// The photo is one element for VoiceOver: what came into sight with a step is said.
    static func announce(_ session: HoldEditorSession) {
        let lines = session.walkLines
        AccessibilityNotification.Announcement("\(lines.first). \(lines.second)").post()
    }

    private func step(_ title: String, _ symbol: String, _ way: Int) -> some View {
        Button {
            session.walk(way)
            Self.announce(session)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 48, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(HoldEditorIconStyle())
        .disabled(!session.canStep(way))
        .accessibilityLabel(title)
    }
}
