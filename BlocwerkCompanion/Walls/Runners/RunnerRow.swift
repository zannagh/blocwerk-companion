import SwiftUI

/// One runner of the wall card, as the web's row: online dot, name and state, the machine, its work, and the reader's
/// controls (the walls an own runner serves and revoking it; approving another admin's shared one).
struct RunnerRow: View {
    let runner: RunnerInfo
    let model: WallRunnersModel
    /// The session may not change runners: the controls stay, disabled.
    let locked: Bool

    @Environment(\.wallAdmin) private var service
    @State private var confirmsApproval = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            title
            Text(RunnerFormat.capabilities(runner)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let work = RunnerFormat.work(runner) {
                Text(work).bwFont(.small).foregroundStyle(runner.currentJob == nil ? Color.bwTextSecondary : .bwText)
            }
            controls.disabled(locked)
        }
        .padding(BWSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.small))
        .opacity(runner.isRevoked ? 0.6 : 1)
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.s) {
            Circle()
                .fill(runner.isOnline ? Color.bwStepDone : .bwStarOff)
                .frame(width: 8, height: 8)
                .accessibilityLabel(runner.isOnline ? "Online" : "Offline")
            Text(runner.name).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text([RunnerFormat.status(runner), RunnerFormat.owner(runner)].compactMap(\.self).joined(separator: " · "))
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            if runner.isRevoked {
                BWBadge(text: "revoked", kind: .danger)
            }
        }
    }

    @ViewBuilder
    private var controls: some View {
        if runner.isMine, !runner.isRevoked {
            HStack(spacing: BWSpace.m) {
                Button(model.walls[runner.id] == nil ? "Walls it serves…" : "Hide walls") {
                    Task { await model.toggleWalls(service, runner: runner) }
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                revoke
            }
            if let walls = model.walls[runner.id] {
                ForEach(walls) { wall in
                    Toggle(wall.name, isOn: Binding(
                        get: { wall.serves },
                        set: { on in Task { await model.setServes(service, runner: runner, wallId: wall.wallId, serves: on) } }))
                        .bwFont(.secondary)
                }
            }
        } else if runner.mayBeApproved {
            Toggle("Let this runner train this wall's photo-real view", isOn: Binding(
                get: { runner.approvedForThisWall },
                set: { on in
                    // Turning it on sends this wall's photos to someone else's machine: asked first.
                    if on {
                        confirmsApproval = true
                    } else {
                        Task { await model.setApproval(service, runner: runner, approved: false) }
                    }
                }))
                .bwFont(.secondary)
                .confirmationDialog(RunnerFormat.approvalQuestion(runner), isPresented: $confirmsApproval, titleVisibility: .visible) {
                    Button("Let it train this wall") { Task { await model.setApproval(service, runner: runner, approved: true) } }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text(RunnerFormat.approvalWarning)
                }
        }
    }

    @ViewBuilder
    private var revoke: some View {
        if model.confirmsRevoke == runner.id {
            Button("Really revoke") { Task { await model.revoke(service, runner: runner) } }
                .buttonStyle(BWDangerButtonStyle(compact: true))
            Button("Keep") { model.confirmsRevoke = nil }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else {
            Button("Revoke") { model.confirmsRevoke = runner.id }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
