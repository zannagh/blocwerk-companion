import SwiftUI

/// What the usage colours mean, to lie on the photo: a patch and a word per step, on two lines where one is too narrow.
struct UsageLegend: View {
    /// Never used is named only while at least one such outline is drawn.
    let showsNever: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Boulders per hold")
                .font(.caption2)
            ViewThatFits(in: .horizontal) {
                row(steps)
                VStack(alignment: .leading, spacing: 2) {
                    row(Array(steps.prefix(3)))
                    row(Array(steps.dropFirst(3)))
                }
            }
        }
        // The photo is small on an iPhone: larger letters would cover it.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .foregroundStyle(.white)
        .padding(BWSpace.s)
        // Darker than the cloud's scale: a coloured hold behind it would read as one more patch.
        .background(.black.opacity(0.88), in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.words(showsNever: showsNever))
    }

    nonisolated static func steps(showsNever: Bool) -> [UsageStep] {
        UsageStep.all.filter { showsNever || $0.from > 0 }
    }

    nonisolated static func words(showsNever: Bool) -> String {
        let never = showsNever ? " Dashed outline: never used." : ""
        return "Boulders per hold.\(never) Colours get lighter with use: 1, 2 or 3, 4 or 5, 6 or more boulders."
    }

    private var steps: [UsageStep] {
        Self.steps(showsNever: showsNever)
    }

    private func row(_ steps: [UsageStep]) -> some View {
        HStack(spacing: BWSpace.s) {
            ForEach(steps, id: \.key) { step in
                HStack(spacing: 3) {
                    patch(step)
                    Text(step.name)
                        .font(.caption)
                        .fixedSize()
                }
            }
        }
    }

    private func patch(_ step: UsageStep) -> some View {
        let shape = RoundedRectangle(cornerRadius: 3)
        return shape
            .fill(step.from > 0 ? Color(step.color) : .clear)
            .overlay {
                if step.from == 0 {
                    shape.strokeBorder(Color(step.color), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                }
            }
            .frame(width: 11, height: 11)
    }
}
