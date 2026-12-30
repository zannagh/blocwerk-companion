import SwiftUI

/// The words under the photo: what is being done, how far it is, and at the end what to do next.
struct RecognitionStatusCard: View {
    let words: RecognitionWords
    /// Look the holds over; nil where the place offers it elsewhere.
    var lookOver: (() -> Void)?
    var anotherPhoto: (() -> Void)?
    var addByHand: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.s) {
                ForEach(Array(words.bars.enumerated()), id: \.offset) { _, share in
                    ProgressView(value: share).tint(words.kind == .done ? .bwSuccessText : .bwAccent)
                }
            }
            .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(words.title).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                        .accessibilityAddTraits(.isHeader)
                    Text(words.more).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                Spacer(minLength: 0)
                Text(words.count).bwFont(.secondary).monospacedDigit().foregroundStyle(.bwText)
            }
            actions
        }
        .padding(BWSpace.l)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
    }

    @ViewBuilder
    private var actions: some View {
        if words.kind == .done, let lookOver {
            Button("Look it over", action: lookOver).buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
        if words.kind == .nothing {
            if let anotherPhoto {
                Button("Use another photo", action: anotherPhoto).buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
            if let addByHand {
                Button("Add holds by hand", action: addByHand).buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
    }
}
