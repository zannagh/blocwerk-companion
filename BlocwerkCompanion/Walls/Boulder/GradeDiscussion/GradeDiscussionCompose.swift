import SwiftUI

/// The field to write a message, and the button to post it.
struct GradeDiscussionCompose: View {
    let model: GradeDiscussionModel
    let prompt: String
    let post: () -> Void

    var body: some View {
        @Bindable var model = model
        HStack(alignment: .bottom, spacing: BWSpace.m) {
            TextField(prompt, text: $model.draft, axis: .vertical)
                .lineLimit(1...4)
                .bwFont(.body)
                .padding(BWSpace.l)
                .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
                .disabled(model.isBusy)
            Button("Post", action: post)
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(!model.canSend)
        }
    }
}
