import SwiftUI

/// Errors and warnings first, then the one hint.
struct NoticeList: View {
    let notices: [String]
    let hint: CaptureHint?

    var body: some View {
        VStack(spacing: BWSpace.s) {
            ForEach(notices, id: \.self) { notice in
                BWNotice(text: notice)
                    .bwShadow(.lg)
            }
            if let hint {
                HintChip(hint: hint)
                    .transition(.opacity)
                    .id(hint.text)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: hint)
    }
}
