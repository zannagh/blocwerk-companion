import SwiftUI

/// "Wall border" for the wall's admins, full screen like the hold editor: draw, change or remove the line around the part
/// of the centre photo that is the wall. Leaving with unsaved changes asks first.
struct WallBorderPage: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var dataSource
    @Environment(InstanceStore.self) private var instances
    @Environment(\.dismiss) private var dismiss
    @Environment(TabBarState.self) private var bar: TabBarState?
    @State private var model: WallBorderModel?
    @State private var data: WallData?
    @State private var failure: String?
    @State private var asksToLeave = false
    /// Where "Discard & leave" goes: back (nil), or what the top bar's Blocwerk asked for.
    @State private var leaving: (() -> Void)?
    /// This page's token for the shared swipe-back guard: leaving clears only the guard it set.
    @State private var guardToken = UUID()

    var body: some View {
        VStack(spacing: 0) {
            WallBorderTopBar(model: model) { leave(then: nil) }
            workArea
            if let model, model.session != nil {
                WallBorderBottomBar(model: model)
            }
        }
        .background(.bwBg)
        .onChange(of: model?.hasChanges ?? false, initial: true) { _, unsaved in
            armGuard(unsaved)
        }
        .onAppear {
            bar?.isHidden = true
            armGuard(model?.hasChanges ?? false)
        }
        .onDisappear {
            bar?.isHidden = false
            WallsLeaveGuard.releaseBack(guardToken)
        }
        .accessibilityAction(.escape) {
            leave(then: nil)
        }
        .confirmationDialog(WallBorderText.leaveQuestion, isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Discard & leave", role: .destructive) {
                discardAndLeave()
            }
            Button("Cancel", role: .cancel) {}
        }
        .task(id: dataSource?.cacheIdentity) {
            await load()
        }
    }

    @ViewBuilder
    private var workArea: some View {
        if let model, let session = model.session {
            WallBorderStage(wallId: wallId, sha: sha(of: session.model.panelId), model: model, session: session)
                .disabled(model.isSaving)
                .overlay(alignment: .top) { notices(model) }
        } else {
            Group {
                if case .unavailable(let words)? = model?.phase {
                    BWNotice(text: words, kind: .info).padding(BWSpace.xl)
                } else if let failure {
                    BWNotice(text: failure, kind: .danger).padding(BWSpace.xl)
                } else {
                    BWLoadingText()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func notices(_ model: WallBorderModel) -> some View {
        VStack(spacing: BWSpace.s) {
            if let failure = model.failure {
                Button { model.failure = nil } label: { BWNotice(text: failure, kind: .danger) }
            }
            if let editor = model.session?.model, let notice = editor.notice {
                Button { editor.notice = nil } label: { BWNotice(text: notice, kind: .info) }
            }
        }
        .buttonStyle(.plain)
        .padding(BWSpace.m)
    }

    private func sha(of panelId: UUID) -> String? {
        data?.wall.panels.first { $0.id == panelId }?.sha
    }

    private func load() async {
        guard let dataSource else {
            failure = "Sign in to change the border."
            return
        }
        do {
            let loaded = try await dataSource.wall(wallId)
            data = loaded
            failure = nil
            if model == nil {
                model = source(loaded).map(WallBorderModel.init)
            }
            await model?.load()
        } catch {
            failure = WallListModel.message(for: error)
        }
    }

    private func source(_ data: WallData) -> WallBorderSource? {
        if DebugLaunch.usesWallFixtures {
            return .fixture(data)
        }
        return instances.client.map { WallBorderSource.instance($0, wallId: wallId) }
    }

    /// While there are unsaved changes, the swipe back and clearing the Walls stack ask first.
    private func armGuard(_ unsaved: Bool) {
        WallsLeaveGuard.armBack(guardToken, unsaved ? { leave(then: nil) } : nil, walls: true)
        WallsLeaveGuard.ask = unsaved ? { then in leave(then: then) } : nil
    }

    private func leave(then: (() -> Void)?) {
        if model?.hasChanges == true {
            leaving = then
            asksToLeave = true
        } else if let then {
            then()
        } else {
            dismiss()
        }
    }

    private func discardAndLeave() {
        model?.discard()
        armGuard(false)
        if let leaving {
            leaving()
        } else {
            dismiss()
        }
    }
}
