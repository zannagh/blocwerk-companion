import SwiftUI

/// One re-detect card: what the detector sees, what accepting does, its doubts, and its two answers.
struct RedetectCard: View {
    let proposal: RedetectProposal
    @Binding var answer: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(RedetectText.heading(proposal)).bwFont(.button).foregroundStyle(.bwTextHeading)
                Spacer()
                if proposal.safe {
                    BWBadge(text: "safe", kind: .success)
                }
            }
            Text(RedetectText.detail(proposal)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            ForEach([RedetectText.why(proposal.doubt), RedetectText.earlier(proposal.earlier)].compactMap(\.self), id: \.self) { note in
                Text(note).bwFont(.small).foregroundStyle(.bwWarningText)
            }
            Picker("Answer", selection: Binding(get: { answer ?? false }, set: { answer = $0 })) {
                Text(RedetectText.acceptLabel(proposal)).tag(true)
                Text(RedetectText.keepLabel(for: proposal)).tag(false)
            }
            .pickerStyle(.segmented)
            .opacity(answer == nil ? 0.7 : 1)
            .accessibilityValue(answer == nil ? "Not answered" : (answer == true ? "Accepted" : "Kept"))
        }
        .bwCard()
    }
}
