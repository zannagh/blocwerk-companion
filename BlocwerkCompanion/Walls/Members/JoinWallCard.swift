import SwiftUI

/// "Join a wall": paste an invite link (or its code) and join. Opening an invite link in the app does the same. A link
/// to help run a gym opens its own page, which asks.
struct JoinWallCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(JoinWallModel.self) private var model
    @Environment(AppLinkModel.self) private var links
    @Environment(AuthStore.self) private var auth
    @Environment(\.openWall) private var openWall

    var body: some View {
        @Bindable var model = model
        BWCard(title: "Join a wall") {
            BWInputField(title: "Paste an invite link", text: $model.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            Button(model.isJoining ? "Joining..." : "Join") {
                if opensGymInvitation() {
                    return
                }
                Task {
                    if let joined = await model.join(
                        model.text, service: WallMembersServices.current(instances: instances),
                        active: instances.active, known: instances.instances) {
                        openWall(joined.wallId)
                    }
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(model.isJoining || model.text.trimmingCharacters(in: .whitespaces).isEmpty)
            if let notice = model.notice {
                Text(notice).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
    }

    /// False for any other link.
    private func opensGymInvitation() -> Bool {
        guard let url = URL(string: model.text.trimmingCharacters(in: .whitespacesAndNewlines)),
              case .pages(let pages, let origin)? = AppLink.parse(url), case .gymInvitation? = pages.first
        else {
            return false
        }
        if links.receive(url, active: instances.active, known: instances.instances, signedIn: auth.state.isSignedIn) {
            model.text = ""
            model.notice = nil
        } else {
            model.notice = JoinWallModel.refusal(AppLink.authority(of: origin) ?? origin.absoluteString)
        }
        return true
    }
}
