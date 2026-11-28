import SwiftUI

/// The link's match code in large monospaced type, with what to do with it.
struct MatchCodeView: View {
    let code: String
    let message: String

    var body: some View {
        VStack(spacing: BWSpace.m) {
            Text("Your code")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
            Text(code)
                .font(.system(size: 34, weight: .semibold, design: .monospaced))
                .foregroundStyle(.bwTextHeading)
                .textSelection(.enabled)
            Text(message)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(BWSpace.xxl)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your code: \(code.map(String.init).joined(separator: " ")). \(message)")
    }
}
