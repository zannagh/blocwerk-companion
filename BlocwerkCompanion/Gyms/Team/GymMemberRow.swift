import SwiftUI

/// One of the people who run a gym. One below the other, so that the largest text still fits.
struct GymMemberRow: View {
    let member: GymMember
    let isReader: Bool
    let isAdmin: Bool
    let isBusy: Bool
    let setRole: (GymTeamRole) -> Void
    let remove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(member.name).bwFont(.body).foregroundStyle(.bwText)
            if isAdmin, !member.isOwner, !isReader, let role = GymTeamRole(rawValue: member.role) {
                Picker("Role of \(member.name)", selection: Binding(get: { role }, set: setRole)) {
                    ForEach(GymTeamRole.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                .disabled(isBusy)
            } else {
                Text(member.roleWords).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if !member.isOwner, isAdmin || isReader {
                Button(isReader ? "Leave" : "Remove", action: remove)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(isBusy)
                    .accessibilityLabel(isReader ? "Leave" : "Remove \(member.name)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, BWSpace.s)
    }
}
