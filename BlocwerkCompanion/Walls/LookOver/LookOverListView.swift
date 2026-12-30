import SwiftUI

/// The look-over as a list: the two views as chips, then the sections; one line at a time is open.
struct LookOverListView: View {
    let model: LookOverDeckModel
    let client: APIClient?
    let showPhoto: (LookOverFinding) -> Void

    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @State private var openId: UUID?
    @State private var asking: LookOverGroupAction?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            if model.listing.hasBoulders {
                chips
            }
            ForEach(model.listing.sections(model.scope, unsureLinks: contract?.served?.settlesUnsureLinks == true)) { section in
                LookOverSectionView(section: section, ask: { asking = $0 }, line: line)
                    .id(section.id)
            }
        }
        .confirmationDialog(asking?.label ?? "", isPresented: isAsking, titleVisibility: .visible) {
            if let action = asking {
                Button(action.label, role: action.isDestructive ? .destructive : nil) {
                    Task { await model.run(action, client: client) }
                }
            }
        } message: {
            Text(asking?.question ?? "")
        }
    }

    private var chips: some View {
        AdaptiveRow {
            chip("On boulders", .onBoulders)
            chip("All findings", .all)
        }
    }

    private func chip(_ title: String, _ scope: LookOverScope) -> some View {
        ReviewFilterChip(title: title, count: "\(model.listing.openCount(scope))", isSelected: model.scope == scope) {
            model.show(scope: scope)
        }
    }

    @ViewBuilder
    private func line(_ finding: LookOverFinding) -> some View {
        if !finding.isOpen {
            LookOverAnsweredLineView(finding: finding, wallId: model.wallId, client: client) {
                Task { await model.undo(finding, client: client) }
            }
        } else {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                LookOverLineView(finding: finding, wallId: model.wallId, client: client, isOpen: openId == finding.id) {
                    openId = openId == finding.id ? nil : finding.id
                }
                if openId == finding.id {
                    LookOverFindingContent(
                        finding: finding, wallId: model.wallId, client: client, isPending: model.isPending,
                        answer: { kind, newHold in Task { await model.answer(finding, kind, newHold: newHold, client: client) } },
                        showPhoto: { showPhoto(finding) })
                }
            }
        }
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { asking != nil }, set: { if !$0 { asking = nil } })
    }
}
