import SwiftUI

/// One re-detect card: what the detector sees, the wall as it is and as it would be, what accepting does, its doubts, and its two answers.
struct RedetectCard: View {
    let proposal: RedetectProposal
    /// The panel's photo; nil while it loads.
    let photo: RedetectPhoto
    let pictures: RedetectPictures?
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
            views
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

    @ViewBuilder
    private var views: some View {
        if let pictures, photo != .missing {
            HStack(alignment: .top, spacing: BWSpace.s) {
                picture(pictures.now, pictures.frame, RedetectText.nowCaption(isEmpty: pictures.now.isEmpty))
                picture(pictures.then, pictures.frame, RedetectText.thenCaption(isEmpty: pictures.then.isEmpty))
            }
        } else {
            Text(RedetectText.noPictures).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private func picture(_ outlines: [RedetectOutline], _ frame: CGRect, _ caption: String) -> some View {
        RedetectPicture(photo: photo.image, frame: frame, outlines: outlines, caption: caption)
    }
}
