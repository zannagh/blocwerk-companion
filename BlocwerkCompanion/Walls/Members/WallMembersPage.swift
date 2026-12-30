import SwiftUI

/// The wall carousel's Members page: the count and the members, each a link to their profile. An admin also changes
/// roles, removes members and renews the invite link. Members decide about their own place on the wall's kiosk tablet. The
/// leaderboard follows.
struct WallMembersPage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var model = WallMembersModel()
    @Environment(\.wallAdmin) private var admin
    @Environment(AuthStore.self) private var auth
    @State private var adminModel: WallAdminModel?
    @State private var removing: WallMember?

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.members.title)
            content
            // As on the web, a read-only guest is offered no place on the tablet.
            if let adminModel, adminModel.settings?.myRole != .guest {
                WallKioskMeCard(wallId: wallId, role: adminModel.settings?.myRole)
            }
            if adminModel?.isAdmin == true {
                InviteRotateCard(newLink: adminModel?.newInvite) { Task { await adminModel?.rotateInvite(admin) } }
            }
            WallLeaderboardCard(wallId: wallId)
        }
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .refreshable { await model.load(wallId, from: service) }
        .task(id: service?.cacheIdentity) {
            await model.load(wallId, from: service)
            let loaded = adminModel ?? WallAdminModel(wallId: wallId)
            await loaded.loadSettings(admin)
            adminModel = loaded
        }
        .confirmationDialog(
            "Remove \(removing?.name ?? "")?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible, presenting: removing
        ) { member in
            Button("Remove from this wall", role: .destructive) { Task { await change { await $0.remove(admin, member.userId) } } }
        } message: { _ in
            Text("They lose access to the wall. Their ascents and comments stay.")
        }
    }

    /// Runs an admin change, then reads the list again so it shows what the instance has.
    private func change(_ work: (WallAdminModel) async -> Bool) async {
        guard let adminModel, await work(adminModel) else {
            return
        }
        await model.load(wallId, from: service)
    }

    private var readerId: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private var service: (any WallMembersService)? {
        WallMembersServices.current(instances: instances)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .failed(let message):
            BWEmptyState(title: "Members are not available", message: message) {
                Button("Try again") { Task { await model.load(wallId, from: service) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let members):
            BWStatTile(value: "\(members.filter { !$0.isHiddenAccount }.count)", label: "Members")
            if let failure = adminModel?.failure {
                BWNotice(text: failure, kind: .danger)
            }
            VStack(spacing: BWSpace.m) {
                ForEach(members) { member in
                    if adminModel?.isAdmin == true {
                        WallMemberAdminRow(
                            member: member, wallId: wallId, isReader: member.userId == readerId,
                            setRole: { role in Task { await change { await $0.setRole(admin, of: member.userId, to: role) } } },
                            remove: { removing = member })
                    } else {
                        WallMemberRow(member: member, wallId: wallId)
                    }
                }
            }
        }
    }
}
