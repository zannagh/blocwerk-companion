import SwiftUI

/// "Where is the photo from?", as the web's form: the source, what it asks for, the statement, then Save. What the
/// statement still lacks before confirming is said under it.
struct TrainingRightsForm: View {
    let project: TrainingProject
    let save: (TrainingRights) -> Void

    @State private var rights = TrainingRights.empty

    var body: some View {
        BWCard(title: "Where is the photo from?") {
            Picker("Source", selection: $rights.source) {
                ForEach(TrainingSource.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.menu)
            if rights.source.asksDetail {
                field(rights.source.detailLabel, text: $rights.detail, axis: .vertical)
            }
            if rights.source == .openLicence {
                Picker("Licence", selection: Binding(get: { rights.licenceName ?? "" }, set: { rights.licenceName = $0.isEmpty ? nil : $0 })) {
                    Text("Choose…").tag("")
                    ForEach(project.openLicences, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
                field("Licence text or notice", text: $rights.licenceText, axis: .vertical)
                field("Author to credit", text: $rights.authorCredit, axis: .horizontal)
            }
            Toggle(isOn: $rights.accepted) {
                Text(project.statement).bwFont(.small).foregroundStyle(.bwText)
            }
            if let missing = project.rightsMissing {
                Text(missing).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Button("Save source") { save(rights) }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
        .onAppear { rights = project.rights }
        .onChange(of: project.rights) { _, stored in rights = stored }
    }

    private func field(_ title: String, text: Binding<String?>, axis: Axis) -> some View {
        TextField(title, text: Binding(get: { text.wrappedValue ?? "" }, set: { text.wrappedValue = $0.isEmpty ? nil : $0 }), axis: axis)
            .textFieldStyle(.roundedBorder)
            .lineLimit(axis == .vertical ? 3...6 : 1...1)
    }
}
