import SwiftUI

/// On a saved scan: "Link to a hold", or where it is linked with "Link again" and "Unlink". Shown on an instance that
/// takes shapes; what the scan is linked to is said on any.
struct ScanLinkControls: View {
    let library: HoldScanLibrary
    let item: HoldScanItem

    @Environment(InstanceStore.self) private var instances
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @State private var notice: String?
    @State private var isRemoving = false
    /// Set while the linking pages are open.
    @State private var linking: ScanLinkModel?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            content
        }
        // Here, not on a link: closing it takes both linking pages off at once.
        .navigationDestination(isPresented: Binding(get: { linking != nil }, set: { if !$0 { linking = nil } })) {
            if let linking {
                ScanLinkPage(model: linking)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let link = item.record.link {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                Text(link.instance == source?.instance ? link.text : "\(link.text) (\(link.host))")
                    .font(.body.bold())
                    .foregroundStyle(.bwTextHeading)
                if item.hasModel, let source {
                    // Under each other where the words are large.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: BWSpace.m) { linked(link, source: source) }
                        VStack(alignment: .leading, spacing: BWSpace.m) { linked(link, source: source) }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(BWSpace.xl)
            .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorderLight) }
        } else if item.hasModel, let source {
            Button("Link to a hold") { open(source) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
        older
        if let notice {
            BWNotice(text: notice, kind: .warning)
        }
    }

    /// Places linked before where the shape may still be.
    @ViewBuilder
    private var older: some View {
        ForEach(item.record.oldLinks ?? [], id: \.self) { old in
            let isHere = old.instance == source?.instance
            BWNotice(text: ScanLinkText.stillThere(old, isHere: isHere), kind: .warning)
            if isHere, let source {
                Button("Remove it") { removeOld(source: source) }
                    .buttonStyle(BWSecondaryButtonStyle())
                    .disabled(isRemoving)
            }
        }
    }

    private func removeOld(source: ScanLinkSource) {
        isRemoving = true
        notice = nil
        Task {
            notice = await ScanLinkCleanup.run(scanId: item.id, library: library, source: source)
            isRemoving = false
        }
    }

    @ViewBuilder
    private func linked(_ link: HoldScanLink, source: ScanLinkSource) -> some View {
        Button("Link again") { open(source) }
            .buttonStyle(BWSecondaryButtonStyle())
        if link.instance == source.instance {
            Button {
                unlink(link, source: source)
            } label: {
                Text(isRemoving ? "Unlinking…" : "Unlink").foregroundStyle(.bwAccent)
            }
            .buttonStyle(BWSecondaryButtonStyle())
            .disabled(isRemoving)
        }
    }

    /// Nil where nothing can be sent.
    private var source: ScanLinkSource? {
        if DebugLaunch.scanLinkSample {
            return .sample
        }
        guard contract?.served?.takesHoldModels == true else {
            return nil
        }
        return instances.client.map(ScanLinkSource.instance)
    }

    private func open(_ source: ScanLinkSource) {
        notice = nil
        let model = ScanLinkModel(scanId: item.id, library: library, source: source)
        model.done = { left in
            notice = left
            linking = nil
        }
        linking = model
    }

    private func unlink(_ link: HoldScanLink, source: ScanLinkSource) {
        isRemoving = true
        notice = nil
        Task {
            do {
                if try await ScanLinkRemoval.remove(link, source: source) == .replaced {
                    notice = ScanLinkText.replacedSince
                }
                library.unlink(item.id)
            } catch {
                notice = ScanLinkText.removal(error)
            }
            isRemoving = false
        }
    }
}
