import SwiftUI

/// The inside of a finding, on the deck's card and in an open line of the list: the pictures before and now, what the
/// update did, the way to the photo, the answers (those that change the wall are asked first), and which of them are final.
struct LookOverFindingContent: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    let isPending: Bool
    /// The second value is the boulders that use the new hold, when not all of them do.
    let answer: (LookOverAnswerKind, [UUID]?) -> Void
    let showPhoto: () -> Void

    @State private var asking: LookOverAnswerKind?
    @State private var choosesBoulders = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(alignment: .top, spacing: BWSpace.s) {
                ForEach(LookOverDeck.pictures(finding)) { picture in
                    ReviewCropImage(
                        path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: picture.view), client: client,
                        caption: picture.caption)
                }
            }
            Text(LookOverCardCopy.detail(finding)).bwFont(.small).foregroundStyle(.bwText)
            if finding.canPointAtPhoto {
                Button("Show it on the photo", action: showPhoto)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            ForEach(LookOverDeck.buttons(finding), id: \.self) { kind in
                Button(LookOverCardCopy.button(finding, kind)) { choose(kind) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            if let note = LookOverCardCopy.finalNote(finding, isPending: isPending) {
                Text(note).bwFont(.caption).foregroundStyle(.bwTextSecondary)
            }
        }
        .confirmationDialog(asking.map { LookOverCardCopy.button(finding, $0) } ?? "", isPresented: isAsking, titleVisibility: .visible) {
            if let kind = asking {
                Button(LookOverCardCopy.button(finding, kind), role: kind == .removeHold ? .destructive : nil) { answer(kind, nil) }
            }
        } message: {
            Text(asking.map { LookOverCardCopy.question(finding, $0) } ?? "")
        }
        .sheet(isPresented: $choosesBoulders) {
            LookOverNewHoldSheet(finding: finding, wallId: wallId, client: client) { answer(.useNewHold, $0) }
        }
    }

    private func choose(_ kind: LookOverAnswerKind) {
        if kind == .useNewHold, !finding.boulders.isEmpty {
            choosesBoulders = true
        } else if kind.asksFirst {
            asking = kind
        } else {
            answer(kind, nil)
        }
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })
    }
}
