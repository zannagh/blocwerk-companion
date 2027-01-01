import SwiftUI

/// One entry: what it is, since when, what somebody wrote, the facts, the way to its page and its answers.
struct AttentionEntryCard: View {
    let entry: AttentionEntry
    let isBusy: Bool
    /// Why the answer given here did not count.
    var failure: String? = nil
    let answer: (AttentionAnswer) -> Void

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL
    @Environment(\.openWallPages) private var openWallPages

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("\(entry.known?.name ?? "") · \(RelativeTime.text(entry.time))")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Text(entry.title)
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if let text = entry.text, !text.isEmpty {
                Text("“\(text)”").bwFont(.body).foregroundStyle(.bwText)
            }
            if entry.known == .accessRequest, let email = entry.email {
                RequesterAddress(
                    email: email, isConfirmed: entry.emailConfirmed != false, copyLabel: "Copy the e-mail address")
            }
            if let detail = entry.detail {
                Text(detail).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            if let website = entry.website, let url = URL(string: website), ["http", "https"].contains(url.scheme?.lowercased()) {
                link(website, label: "Website of \(entry.title)", isExternal: true) { openURL(url) }
            }
            pageLink
            answers
            if let failure {
                BWNotice(text: failure, kind: .danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }

    @ViewBuilder
    private var answers: some View {
        if entry.answers?.isEmpty == false {
            if entry.known?.isAnsweredInApp == true {
                if entry.joinWallId != nil || entry.disputedQuestion != nil {
                    AttentionAnswerButtons(entry: entry, answer: answer)
                        .disabled(isBusy)
                }
            } else {
                link("Answer on the website", label: "Answer \(entry.title) on the website", isExternal: true) {
                    open(AttentionDestination.websitePage)
                }
            }
        }
    }

    @ViewBuilder
    private var pageLink: some View {
        let text = entry.known?.linkText ?? "Open"
        switch AttentionDestination.of(entry) {
        case .app(let routes):
            link(text, label: "\(text): \(entry.title)") { openWallPages?(routes) }
        case .web(let path):
            link(text, label: "\(text): \(entry.title), on the website", isExternal: true) { open(path) }
        case nil:
            EmptyView()
        }
    }

    private func link(_ text: String, label: String, isExternal: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: BWSpace.s) {
                Text(text).multilineTextAlignment(.leading)
                Image(systemName: isExternal ? "arrow.up.right.square" : "chevron.right")
            }
            .bwFont(.secondary)
            .foregroundStyle(.bwAccent)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func open(_ path: String) {
        if let url = instances.pageURL(path) {
            openURL(url)
        }
    }
}
