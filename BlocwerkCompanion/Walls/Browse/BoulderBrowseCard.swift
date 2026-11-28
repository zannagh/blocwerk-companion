import SwiftUI

/// One card of the browser: icon, label and how many families it holds. A card with none is greyed out, says
/// "None yet" and cannot be opened, as on the web (All always can).
struct BoulderBrowseCard: View {
    let label: String
    let symbol: String
    let count: Int
    var isHero = false
    var alwaysOpens = false
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Image(systemName: symbol)
                    .font(.system(size: isHero ? 26 : 20, weight: .medium))
                    .foregroundStyle(isEmpty ? Color.bwTextSecondary : .bwAccent)
                Spacer(minLength: 0)
                Text(label)
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                    .lineLimit(2)
                Text(isEmpty ? "None yet" : "\(count)")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: isHero ? 96 : 110, alignment: .leading)
            .padding(BWSpace.l)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder) }
            .opacity(isEmpty ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isEmpty)
        .accessibilityLabel("\(label), \(isEmpty ? "none yet" : "\(count) boulders")")
    }

    private var isEmpty: Bool {
        count == 0 && !alwaysOpens
    }
}
