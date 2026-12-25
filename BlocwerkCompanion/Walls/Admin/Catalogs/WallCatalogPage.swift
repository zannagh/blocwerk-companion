import SwiftUI

/// The wall's own boulder styles or hold types: rename, hide or bring back, and add. Nothing is deleted.
struct WallCatalogPage: View {
    let model: WallCatalogModel

    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallDataSource) private var source
    @State private var newName = ""

    var body: some View {
        ScrollViewReader { proxy in
            page
                // The keyboard may be up: the sentence and its field are brought to where they can be read.
                .onChange(of: model.revision) {
                    Task {
                        withAnimation { proxy.scrollTo(Self.failureId, anchor: .center) }
                    }
                }
        }
    }

    private static let failureId = "failure"

    private var page: some View {
        BWPage {
            BWBackTitle(title: model.kind.title)
            Text(model.kind.explanation)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            VStack(spacing: BWSpace.l) {
                ForEach(model.own) { entry in
                    WallCatalogRow(entry: entry) { change in
                        run { await model.change(entry.flag, change, with: service) }
                    }
                    .id("\(entry.flag)-\(model.revision)")
                    if model.failedFlag == entry.flag {
                        failure
                    }
                }
                if model.catalog?.canAdd ?? 0 > 0 {
                    addForm
                } else if model.failedFlag == nil {
                    failure
                }
            }
            .disabled(model.isBusy)
        }
        .bwTopBar()
        .task { await model.load(from: service) }
        .onChange(of: model.failure) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    /// What went wrong, right under what it is about.
    @ViewBuilder
    private var failure: some View {
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
                .id(Self.failureId)
        }
    }

    private var addForm: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            BWInputField(title: model.kind.placeholder, text: $newName)
                .accessibilityLabel(model.kind.newNameLabel)
                .onChange(of: newName) { _, name in
                    if name.count > WallCatalogKind.nameLimit {
                        newName = String(name.prefix(WallCatalogKind.nameLimit))
                    }
                }
                .onSubmit(add)
            if model.failedFlag == nil {
                failure
            }
            Button(model.kind.addTitle, action: add)
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func add() {
        run {
            let isAdded = await model.add(newName, with: service)
            if isAdded {
                newName = ""
            }
            return isAdded
        }
    }

    /// The wall's documents carry the names the setter offers, so they are read again after a change.
    private func run(_ change: @escaping () async -> Bool) {
        Task {
            if await change() {
                _ = try? await source?.wall(model.wallId)
            }
        }
    }

    private var service: (any WallCatalogService)? {
        WallCatalogServices.current(instances: instances)
    }
}
