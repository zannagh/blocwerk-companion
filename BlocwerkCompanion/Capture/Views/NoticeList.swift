import SwiftUI

struct NoticeList: View {
    let notices: [String]
    let hints: [CaptureHint]

    var body: some View {
        VStack(spacing: BWSpace.s) {
            ForEach(notices, id: \.self) { notice in
                BWNotice(text: notice)
                    .bwShadow(.lg)
            }
            if !hints.isEmpty {
                HStack(spacing: BWSpace.s) {
                    ForEach(hints, id: \.self) { hint in
                        HintChip(hint: hint)
                    }
                }
            }
        }
    }
}
