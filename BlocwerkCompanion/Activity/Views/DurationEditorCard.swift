import SwiftUI

/// The activity's length as the web edits it: minutes in a number field and Save; "auto-estimated" until it is set by
/// hand.
struct DurationEditorCard: View {
    let detail: ActivityDetail
    let model: ActivityDetailViewModel
    let save: (Int) async -> Void

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Duration").bwFont(.overline).foregroundStyle(.bwTextSecondary)
            Text(ActivityFormat.minutes(Double(detail.durationMinutes)))
                .bwFont(.stat)
                .foregroundStyle(.bwTextHeading)
            HStack(spacing: BWSpace.m) {
                BWInputField(title: "Minutes", text: $text)
                    .keyboardType(.numberPad)
                    .focused($isFocused)
                    .frame(width: 110)
                Text("min").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                Button(model.isSaving ? "Saving..." : "Save") {
                    isFocused = false
                    Task { await save(Int(text) ?? detail.durationMinutes) }
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(model.isSaving || Int(text) == nil)
                if model.saved {
                    Text("Saved ✓").bwFont(.small).foregroundStyle(.bwSuccessText)
                }
            }
            if !detail.durationIsManual {
                Text(detail.timeSource == "Health"
                    ? "taken from a workout in Apple Health — set it to override"
                    : "auto-estimated from the span of logged items — set it to override")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let error = model.saveError {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .bwCard(padding: BWSpace.xxl)
        .onAppear { text = String(detail.durationMinutes) }
        .onChange(of: detail.durationMinutes) { _, minutes in text = String(minutes) }
    }
}
