import SwiftUI

/// How to film a wall, in four short steps, before recording.
struct ScanSteps: View {
    static let steps = [
        "Far pass first: from 3–4 m, sweep the whole wall once.",
        "Then close passes at about 1–1.5 m, from the left and from the right; film overhangs from below.",
        "Keep moving slowly; the screen edge turns amber when it's too fast.",
        "Finish where you started. No hurry: pause any time.",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                    Text("\(index + 1)")
                        .bwFont(.chip)
                        .monospacedDigit()
                        .foregroundStyle(.bwAccent)
                    Text(step)
                        .bwFont(.caption)
                        .foregroundStyle(.bwText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
