import SwiftUI

/// The app's own guided capture of a hold on the wall.
struct HoldGuideView: View {
    @State private var guide: HoldGuide
    let onClose: () -> Void

    init(item: HoldScanItem, onClose: @escaping () -> Void) {
        _guide = State(initialValue: HoldGuide(item: item))
        self.onClose = onClose
    }

    var body: some View {
        HoldGuideCameraView(session: guide.session, box: guide.box) { guide.mark($0) }
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                HoldCaptureWords(text: guide.words) {
                    guide.finish()
                    onClose()
                }
            }
            .overlay(alignment: .bottom) {
                panel
                    .padding(BWSpace.xl)
                    .frame(maxWidth: .infinity)
                    .bwHUDPanel()
                    .padding(BWSpace.xl)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: guide.pictures)
            .sensoryFeedback(.success, trigger: guide.coverage.isEnough)
            .task { await guide.run() }
    }

    @ViewBuilder
    private var panel: some View {
        switch guide.phase {
        case .aiming:
            Text("Stand about half a metre in front of the hold, with some wall in view.")
                .bwFont(.secondary)
        case .sizing:
            sizing
        case .capturing:
            capturing
        case .ended(let reason):
            HoldCaptureEnd(pictures: guide.pictures, reason: reason, onClose: onClose)
        }
    }

    private var sizing: some View {
        VStack(spacing: BWSpace.xl) {
            let width = guide.box?.width ?? 0.25
            Slider(
                value: Binding(get: { width }, set: { guide.resize($0) }), in: HoldBox.widths
            ) {
                Text("Width of the box")
            }
            .accessibilityValue("\(Int(width * 100)) centimetres")
            Text("Box \(Int((width * 100).rounded())) cm wide. Tap the hold again to move it.")
                .bwFont(.small)
            Button("Start") { guide.start() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
    }

    private var capturing: some View {
        HStack(spacing: BWSpace.xl) {
            CoverageDial(coverage: guide.coverage, current: guide.field)
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("\(guide.pictures) pictures").bwFont(.body).monospacedDigit()
                Text(advice).bwFont(.small).foregroundStyle(.bwTextSecondary)
                if guide.coverage.isEnough {
                    Button("Finish") { guide.finish() }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    Button("Finish") { guide.finish() }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                        .disabled(!guide.canFinish)
                }
            }
        }
    }

    private var advice: String {
        guide.coverage.isComplete
            ? "Seen from all sides."
            : guide.coverage.isEnough ? "Enough. Fill more fields for a better shape." : "Fill the fields of the circle."
    }
}
