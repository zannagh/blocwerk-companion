import SwiftUI

/// The photo of the asked hold's panel with the hint over it; a text where there is none to show.
struct LookOverPhotoArea: View {
    let model: LookOverPhotoModel
    let finding: LookOverFinding
    let obscuredBottom: CGFloat
    let webURL: URL?
    let readAgain: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        switch finding.panelId.flatMap({ model.panels[$0] }) ?? .loading {
        case .loading:
            message { ProgressView() }
        case .shown(let photo):
            LookOverStage(photo: photo, state: state, tapped: model.tap, moved: { model.showsHint = false })
                .overlay(alignment: .top) { hint }
        case .noPhoto:
            message {
                text(LookOverCardCopy.photoMissing)
                readAgainButton
            }
        case .unsupported:
            message {
                text(LookOverCardCopy.noHoldsRoute)
                if let webURL {
                    Button("Open on the web") { openURL(webURL) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        case .failed(let failure):
            message {
                text(failure)
                readAgainButton
            }
        }
    }

    private var readAgainButton: some View {
        Button("Read again", action: readAgain)
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }

    private var state: LookOverStageState {
        let holds = finding.panelId.flatMap { model.holds[$0] } ?? []
        let old = model.old(finding)
        let spot = CGRect(x: finding.spotX, y: finding.spotY, width: 0, height: 0)
        return LookOverStageState(
            findingId: finding.id, holds: holds.filter { !$0.kept && $0.id != finding.details.holdId }, old: old,
            marked: model.marked(finding), focus: old.map { $0.path(in: CGSize(width: 1, height: 1)).boundingRect } ?? spot,
            obscuredBottom: obscuredBottom)
    }

    /// Gone once the photo is moved or tapped; a tap goes through it. Where the hold is not among the photo's holds, a tap
    /// does nothing, so that stays.
    @ViewBuilder
    private var hint: some View {
        let isPlaced = model.old(finding) != nil
        if model.showsHint || !isPlaced {
            Text(isPlaced ? LookOverCardCopy.tapHint(canReassign: finding.details.canReassign) : LookOverCardCopy.notOnPhoto)
                .bwFont(.small).foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(BWSpace.m)
                .background(.black.opacity(0.8), in: .rect(cornerRadius: BWRadius.md))
                .padding(BWSpace.m)
                .allowsHitTesting(false)
        }
    }

    private func message<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: BWSpace.m, content: content)
            .padding(BWSpace.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func text(_ text: String) -> some View {
        Text(text).bwFont(.body).foregroundStyle(.bwText).multilineTextAlignment(.center)
    }
}
