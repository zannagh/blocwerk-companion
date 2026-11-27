import SwiftUI

struct NoticeList: View {
    let notices: [String]
    let hints: [CaptureHint]

    var body: some View {
        VStack(spacing: 6) {
            ForEach(notices, id: \.self) { notice in
                Text(notice)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
            }
            if !hints.isEmpty {
                HStack(spacing: 6) {
                    ForEach(hints, id: \.self) { hint in
                        Label(hint.text, systemImage: hint.systemImage)
                            .font(.callout.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.orange, in: .capsule)
                            .foregroundStyle(.black)
                    }
                }
            }
        }
    }
}
