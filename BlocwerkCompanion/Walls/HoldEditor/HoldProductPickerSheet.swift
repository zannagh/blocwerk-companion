import SwiftUI

/// Searches the manufacturer, then its product.
struct HoldProductPickerSheet: View {
    /// The hold's product now, marked in the list.
    let present: UUID?

    @State private var model: HoldProductPickerModel
    @Environment(\.dismiss) private var dismiss

    init(model: HoldProductPickerModel, present: UUID?) {
        _model = State(wrappedValue: model)
        self.present = present
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                header
                if let maker = model.maker {
                    Text(maker.name).bwFont(.secondary).foregroundStyle(.bwText)
                    Button("Change manufacturer") { model.back() }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .disabled(model.isSending)
                }
                BWInputField(
                    title: model.maker == nil ? "Manufacturer" : "Product",
                    text: Binding(get: { model.typed }, set: { model.type($0) }))
                    .autocorrectionDisabled()
                    .disabled(model.isSending)
                status
                HoldProductList(model: model, present: present)
            }
            .padding(BWSpace.xxl)
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBgSurface)
        .task(id: model.maker) { await model.load() }
        .onChange(of: model.isDone) { _, done in
            if done {
                dismiss()
            }
        }
        .onDisappear { model.close() }
    }

    private var header: some View {
        HStack {
            Text("Product").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                model.close()
                dismiss()
            } label: {
                Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(HoldEditorIconStyle())
            .accessibilityLabel("Close")
        }
    }

    @ViewBuilder
    private var status: some View {
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
            Button("Try again") { Task { await model.retry() } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else if model.isSending {
            Text("Adding…").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        } else if model.isLoading {
            BWLoadingText()
        }
    }
}
