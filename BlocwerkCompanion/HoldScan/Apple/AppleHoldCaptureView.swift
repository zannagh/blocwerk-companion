import RealityKit
import SwiftUI

/// Apple's guided capture with our words and buttons.
struct AppleHoldCaptureView: View {
    @State private var capture: AppleHoldCapture
    let onClose: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    init(item: HoldScanItem, onClose: @escaping () -> Void) {
        _capture = State(initialValue: AppleHoldCapture(item: item))
        self.onClose = onClose
    }

    var body: some View {
        ObjectCaptureView(session: capture.session)
            .hideObjectReticle(capture.way != .looseObject)
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                HoldCaptureWords(text: words) {
                    if capture.leave() {
                        onClose()
                    }
                }
            }
            .overlay(alignment: .bottom) {
                panel
                    .padding(BWSpace.xl)
                    .frame(maxWidth: .infinity)
                    .bwHUDPanel()
                    .padding(BWSpace.xl)
            }
            .task { await capture.run() }
            // Only the background: a notification or Control Center must not stop the pictures.
            .onChange(of: scenePhase == .background) { _, isHidden in
                capture.appIsVisible(!isHidden)
            }
    }

    private var words: String {
        AppleCaptureWords.text(state: capture.session.state, feedback: capture.session.feedback, way: capture.way)
    }

    @ViewBuilder
    private var panel: some View {
        if let end = capture.end {
            HoldCaptureEnd(pictures: capture.savedPictures, reason: end.isEmpty ? nil : end, onClose: onClose)
        } else {
            switch capture.session.state {
            case .ready:
                Button(capture.way == .looseObject ? "Find the hold" : "Start") { capture.goOn() }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            case .detecting:
                HStack(spacing: BWSpace.m) {
                    Button("Try again") { capture.session.resetDetection() }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                    Button("Start") { capture.goOn() }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                }
            case .capturing:
                capturing
            default:
                ProgressView()
            }
        }
    }

    private var capturing: some View {
        VStack(spacing: BWSpace.m) {
            Text("\(capture.session.numberOfShotsTaken) of at most \(capture.session.maximumNumberOfInputImages) pictures")
                .bwFont(.body)
                .monospacedDigit()
            if capture.session.userCompletedScanPass {
                Text("The round is full. That is enough for most holds.")
                    .bwFont(.small)
                Button("Another round, higher or lower") { capture.session.beginNewScanPass() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            Button("Finish") { capture.finish() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!capture.canFinish)
        }
    }
}
