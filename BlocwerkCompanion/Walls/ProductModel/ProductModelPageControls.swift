import SwiftUI

/// Under the shape: how to move it, its size, and the buttons that turn it.
struct ProductModelPageControls: View {
    let model: ProductModelPageModel

    @Environment(\.dynamicTypeSize) private var typeSize

    private var isShown: Bool {
        model.status == nil
    }

    var body: some View {
        VStack(spacing: BWSpace.m) {
            // At the large text sizes the buttons come first: below the words they would be off the screen.
            if typeSize.isAccessibilitySize {
                buttons
                words
            } else {
                words
                buttons
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var words: some View {
        if isShown {
            Text(ProductModelWords.hint)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let size = model.size {
            ViewThatFits(in: .horizontal) {
                HStack {
                    label
                    Spacer(minLength: BWSpace.m)
                    value(size)
                }
                VStack { label; value(size) }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { turns }
            VStack(spacing: BWSpace.m) { turns }
        }
        .disabled(!isShown)
    }

    private var label: some View {
        Text("Size").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }

    private func value(_ size: String) -> some View {
        Text(size).bwFont(.secondary).foregroundStyle(.bwTextHeading)
    }

    @ViewBuilder
    private var turns: some View {
        Button("Turn left") { model.turn(-1) }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        Button("Turn right") { model.turn(1) }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
