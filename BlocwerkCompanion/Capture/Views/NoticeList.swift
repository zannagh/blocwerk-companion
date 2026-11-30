import SwiftUI

/// Errors and warnings first, then a one-time note the climber can close, then the one hint.
struct NoticeList: View {
    let notices: [String]
    var note: String?
    var dismissNote: () -> Void = {}
    let hint: CaptureHint?

    var body: some View {
        VStack(spacing: BWSpace.s) {
            ForEach(notices, id: \.self) { notice in
                BWNotice(text: notice)
                    .bwShadow(.lg)
            }
            if let note {
                DismissibleNotice(text: note, dismiss: dismissNote)
                    .bwShadow(.lg)
                    .transition(.opacity)
            }
            if let hint {
                HintChip(hint: hint)
                    .transition(.opacity)
                    .id(hint.text)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: hint)
        .animation(.easeInOut(duration: 0.25), value: note)
    }
}
