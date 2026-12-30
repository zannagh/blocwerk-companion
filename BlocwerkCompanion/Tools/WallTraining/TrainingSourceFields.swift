import SwiftUI

/// Why the owner may share a photo somebody else took, with what each reason needs.
struct TrainingSourceFields: View {
    @Binding var rights: TrainingRights
    let openLicences: [String]

    var body: some View {
        Picker("Why may you share it?", selection: $rights.source) {
            ForEach([TrainingSource.notStated, .permission, .openLicence, .other], id: \.self) {
                Text($0 == .notStated ? "Why may you share it?" : $0.title).tag($0)
            }
        }
        .pickerStyle(.menu)
        if rights.source.asksDetail {
            field(rights.source.detailLabel, text: $rights.detail, axis: .vertical)
        }
        if rights.source == .openLicence {
            Picker("Licence", selection: Binding(get: { rights.licenceName ?? "" }, set: { rights.licenceName = $0.isEmpty ? nil : $0 })) {
                Text("Choose…").tag("")
                ForEach(openLicences, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            field("Licence text or notice", text: $rights.licenceText, axis: .vertical)
            field("Author to credit", text: $rights.authorCredit, axis: .horizontal)
        }
    }

    private func field(_ title: String, text: Binding<String?>, axis: Axis) -> some View {
        TextField(title, text: Binding(get: { text.wrappedValue ?? "" }, set: { text.wrappedValue = $0.isEmpty ? nil : $0 }), axis: axis)
            .textFieldStyle(.roundedBorder)
            .lineLimit(axis == .vertical ? 3...6 : 1...1)
    }
}
