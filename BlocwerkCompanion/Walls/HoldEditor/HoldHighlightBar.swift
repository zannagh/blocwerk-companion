import SwiftUI

/// While the highlight "Changes" is on, over the photo: the end of the highlight, a chip per kind (only this one, or all
/// again), and the walk from one bright hold to the next.
struct HoldHighlightBar: View {
    let session: HoldEditorSession

    private static let plate = Color(red: 18 / 255, green: 18 / 255, blue: 30 / 255).opacity(0.9)

    var body: some View {
        VStack(spacing: BWSpace.s) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BWSpace.s) {
                    stop
                    ForEach(PanelHoldChange.Kind.allCases, id: \.self) { kind in
                        if let count = session.changeCounts[kind] {
                            chip(kind, count)
                        }
                    }
                }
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

    private func chip(_ kind: PanelHoldChange.Kind, _ count: Int) -> some View {
        let look = HoldChangeLook(kind)
        let isOnly = session.highlight.only == kind
        return Button { session.highlight.choose(kind) } label: {
            HStack(spacing: BWSpace.s) {
                HoldChangeSign(look: look)
                Text(look.name).bwFont(.secondary).fontWeight(.semibold)
                Text("\(count)").bwFont(.secondary).fontWeight(.bold).monospacedDigit()
            }
            .lineLimit(1)
            .foregroundStyle(isOnly ? Color.black : .white)
            .padding(.horizontal, BWSpace.m)
            .frame(minHeight: 44)
            .background(isOnly ? Color.white : Self.plate, in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.28), lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(look.name), \(count == 1 ? "1 hold" : "\(count) holds")")
        .accessibilityHint(isOnly ? "Shows all changes again" : "Shows only these")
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

    private func step(_ title: String, _ symbol: String, _ way: Int) -> some View {
        Button {
            session.walk(way)
            // The photo is one element for VoiceOver: what came into sight is said.
            let lines = session.walkLines
            AccessibilityNotification.Announcement("\(lines.first). \(lines.second)").post()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 48, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(HoldEditorIconStyle())
        .disabled(session.changeCounts.isEmpty)
        .accessibilityLabel(title)
    }
}
