import SwiftUI

/// The last step: which hold of the set it is, who will see the shape, and Link.
struct ScanLinkSetPage: View {
    @Bindable var model: ScanLinkModel

    var body: some View {
        BWPage {
            BWBackTitle(title: members.isEmpty ? "Link" : "Which one of the set?")
            if let product = model.picked, let wall = model.wall {
                Text("\(product.name) on \(wall.name)").bwFont(.body).foregroundStyle(.bwText)
                if !members.isEmpty {
                    grid
                }
                if let file = model.shapeFile {
                    HoldModelView(url: file, height: 220, bringsLight: true)
                }
                if model.replaces {
                    BWNotice(text: "There is a 3D shape here already. Linking replaces it.", kind: .warning)
                }
                BWNotice(text: ScanLinkText.warning(wall: wall.name), kind: .info)
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                Button(model.isSending ? "Sending…" : "Link") { Task { await model.send() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(!model.canLink)
            }
        }
        .bwTopBar()
    }

    private var members: [HoldProductSetHold] {
        model.picked?.set ?? []
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: BWSpace.m)], spacing: BWSpace.m) {
            ForEach(members) { member in
                Button {
                    model.memberId = member.id
                } label: {
                    tile(member)
                }
                .buttonStyle(.plain)
                .disabled(model.isSending)
                .accessibilityLabel("Hold \(member.name)")
                .accessibilityAddTraits(model.memberId == member.id ? .isSelected : [])
            }
        }
    }

    private func tile(_ member: HoldProductSetHold) -> some View {
        let isOn = model.memberId == member.id
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        return Text(member.name)
            .font(.body.bold())
            .foregroundStyle(.bwTextHeading)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isOn ? Color.bwAccentSoft : .bwBgSurface, in: shape)
            .overlay { shape.strokeBorder(isOn ? Color.bwAccent : .bwBorder, lineWidth: 1.5) }
            .contentShape(.rect)
    }
}
