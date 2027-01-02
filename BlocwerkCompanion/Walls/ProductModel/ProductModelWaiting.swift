import SwiftUI

/// In place of the shape while it is not there: loading, slow, or why not, with another try.
struct ProductModelWaiting: View {
    let model: ProductModelPageModel
    let retry: () -> Void

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: BWSpace.l) {
                    if !model.canRetry {
                        ProgressView()
                    }
                    Text(model.status ?? "")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                        .multilineTextAlignment(.center)
                    if model.canRetry {
                        Button("Try again", action: retry)
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
                .padding(BWSpace.xl)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
