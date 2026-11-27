import SwiftUI

struct RecordButton: View {
    @Environment(CaptureController.self) private var controller

    private var isRecording: Bool {
        controller.phase == .recording
    }

    var body: some View {
        Button {
            if isRecording {
                Task { await controller.stopRecording() }
            } else {
                controller.startRecording()
            }
        } label: {
            Label(
                isRecording ? "Stop" : "Record",
                systemImage: isRecording ? "stop.circle.fill" : "record.circle")
        }
        .buttonStyle(.bwPrimary)
        .disabled(controller.phase == .finishing || (!isRecording && controller.thermal == .stop))
    }
}
