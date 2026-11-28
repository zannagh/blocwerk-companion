import SwiftUI

/// The web's stepper: a label over joined −− − value + ++ buttons, 44 pt tall.
struct StepperRow: View {
    let title: String
    let value: String
    /// Each step's label and what it does, left to right around the value.
    let before: [(String, () -> Void)]
    let after: [(String, () -> Void)]

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title).bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwText)
            HStack(spacing: 0) {
                ForEach(Array(before.enumerated()), id: \.offset) { button($0.element.0, $0.element.1) }
                Text(value)
                    .bwFont(.stat)
                    .font(.system(size: 20.8, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.bwTextHeading)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(alignment: .top) { Rectangle().fill(.bwBorder).frame(height: 2) }
                    .overlay(alignment: .bottom) { Rectangle().fill(.bwBorder).frame(height: 2) }
                ForEach(Array(after.enumerated()), id: \.offset) { button($0.element.0, $0.element.1) }
            }
            .clipShape(.rect(cornerRadius: BWRadius.small))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.small).strokeBorder(.bwBorder, lineWidth: 2) }
        }
    }

    private func button(_ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.bwText)
                .frame(width: 44, height: 44)
                .background(.bwBgSurface)
                .overlay { Rectangle().strokeBorder(.bwBorder, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }
}
