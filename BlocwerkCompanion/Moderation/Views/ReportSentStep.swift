import SwiftUI

/// After sending: the promise to review it as soon as possible, what became of the item, and "Also block" whom it is by.
struct ReportSentStep: View {
    let model: ReportModel
    let block: () -> Void
    let done: () -> Void

    @Environment(\.moderation) private var moderation

    var body: some View {
        BWNotice(text: "Thanks. We review every report as soon as possible.", kind: .success)
        if let hiddenText {
            Text(hiddenText)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        }
        if let author = blockable {
            if model.step == .blocked {
                BWNotice(text: "You blocked \(author.name). \(BlockText.consequence)", kind: .info)
            } else {
                Text(BlockText.consequence)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                Button(action: block) {
                    if model.isWorking {
                        ProgressView()
                    } else {
                        Text("Also block \(author.name)")
                    }
                }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                .disabled(model.isWorking)
            }
        }
        Button("Done", action: done)
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(model.isWorking)
    }

    /// Nil for a gym: reporting one changes nothing for the reader.
    private var hiddenText: String? {
        switch model.target.kind {
        case .gym: nil
        case .person: "Their profile stays visible. Block them to hide what they post."
        case .boulder where model.target.isInGym: "The gym's team decides what happens to it."
        case .boulder: "The boulder stays on the wall until its admins change or remove it."
        case .accessRequest: "The request is off your list for now. The wall's other admins still see it."
        default: "This \(model.target.kind.noun) is hidden for you on this iPhone."
        }
    }

    /// Whom "Also block" offers: whom the item is by, never the reader.
    private var blockable: ReportAuthor? {
        guard let author = model.target.author, author.id != moderation?.readerId else {
            return nil
        }
        return author
    }
}
