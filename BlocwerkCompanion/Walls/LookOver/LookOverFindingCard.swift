import SwiftUI

/// One finding on the look-over deck: what it is about, the pictures before and now, what the update did, the boulders
/// on the hold, and its answers; those that change the wall are asked first.
struct LookOverFindingCard: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    let canSkip: Bool
    let webURL: URL?
    let answer: (LookOverAnswerKind) -> Void
    let skip: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var asking: LookOverAnswerKind?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(LookOverCardCopy.heading(finding)).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(boulderLine).bwFont(.small).foregroundStyle(.bwTextSecondary)
            HStack(alignment: .top, spacing: BWSpace.s) {
                ForEach(LookOverDeck.pictures(finding)) { picture in
                    ReviewCropImage(
                        path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: picture.view), client: client,
                        caption: picture.caption)
                }
            }
            Text(LookOverCardCopy.detail(finding)).bwFont(.small).foregroundStyle(.bwText)
            ForEach(LookOverDeck.buttons(finding), id: \.self) { kind in
                Button(LookOverCardCopy.button(finding, kind)) {
                    if kind.asksFirst {
                        asking = kind
                    } else {
                        answer(kind)
                    }
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            if LookOverDeck.needsPhoto(finding), let webURL {
                Text(LookOverCardCopy.onTheWeb).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button("Open on the web") { openURL(webURL) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            if canSkip {
                Button("Skip for now", action: skip)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .bwCard()
        .confirmationDialog(asking.map { LookOverCardCopy.button(finding, $0) } ?? "", isPresented: isAsking, titleVisibility: .visible) {
            if let kind = asking {
                Button(LookOverCardCopy.button(finding, kind), role: kind == .removeHold ? .destructive : nil) { answer(kind) }
            }
        } message: {
            Text(asking.map { LookOverCardCopy.question(finding, $0) } ?? "")
        }
    }

    private var boulderLine: String {
        finding.boulders.isEmpty ? LookOverCardCopy.usedBy(0) : "\(LookOverCardCopy.usedBy(finding.boulders.count)): \(LookOverCardCopy.names(finding))"
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })
    }
}
