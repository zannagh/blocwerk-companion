import SwiftUI

/// "Who runs this gym": the roles, and for admins the changes. The maintainer's role is nobody's to change or give up.
struct GymTeamCard: View {
    let model: GymSettingsModel
    let readerId: UUID?

    @State private var leaving: GymMember?

    var body: some View {
        BWCard(title: "Who runs this gym") {
            Text("Admins and moderators have the same role on every wall of the gym. Only they see this list.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            ForEach(model.members) { member in
                GymMemberRow(
                    member: member, isReader: member.userId == readerId, isAdmin: model.isAdmin, isBusy: model.isBusy,
                    setRole: { role in Task { await model.setRole(role, of: member) } },
                    remove: { leaving = member })
            }
            GymSettingsNotice(model: model, place: .team)
        }
        .confirmationDialog(
            leaving.map { isReader($0) ? "Leave" : "Remove \($0.name)" } ?? "", isPresented: asks, titleVisibility: .visible,
            presenting: leaving
        ) { member in
            Button(isReader(member) ? "Leave" : "Remove", role: .destructive) {
                Task { await model.remove(member, isReader: isReader(member)) }
            }
        } message: { member in
            Text(isReader(member) ? Self.leaveQuestion : Self.removeQuestion(member.name))
        }
    }

    static let leaveQuestion = "Stop helping to run this gym? You lose your role here and on the gym's walls. Walls you "
        + "added stay yours, and you can still take them out of the gym. You need a new invitation to come back."

    static func removeQuestion(_ name: String) -> String {
        "Remove \(name)? They lose their role here and on the gym's walls. Walls they added stay theirs, and they can "
            + "still take them out of the gym."
    }

    private var asks: Binding<Bool> {
        Binding(get: { leaving != nil }, set: { if !$0 { leaving = nil } })
    }

    private func isReader(_ member: GymMember) -> Bool {
        member.userId == readerId
    }
}
