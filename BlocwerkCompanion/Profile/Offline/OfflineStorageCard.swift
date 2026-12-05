import SwiftUI

/// "Offline storage" in App settings: what this iPhone keeps of the active instance's walls so they open fast and without a signal, per
/// wall, with Remove for one and a confirmed Clear for all. Unsent ticks and comments are kept.
struct OfflineStorageCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model = OfflineStorageModel()
    @State private var confirmsClear = false
    @State private var removing: OfflineWallUsage?

    var body: some View {
        BWCard(title: "Offline storage") {
            Text("Blocwerk keeps your walls on this device, so they open fast and keep working on a weak signal at the gym or when Blocwerk itself is down. This is always on.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if model.isLoaded {
                content
            } else {
                BWLoadingText()
            }
        }
        .task(id: instances.active) { await model.refresh(instance: instances.active) }
        .confirmationDialog("Remove every wall saved on this device?", isPresented: $confirmsClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { Task { await model.clear(instance: instances.active) } }
        } message: {
            Text("Your walls download again the next time you open Blocwerk. Unsent ticks and comments are kept.")
        }
        .confirmationDialog(
            "Remove \(removing?.name ?? "this wall") from this device?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let wall = removing {
                    Task { await model.remove(wall, instance: instances.active) }
                }
            }
        } message: {
            Text("It downloads again the next time you open it.")
        }
    }

    @ViewBuilder
    private var content: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
            Text(OfflineStorageText.bytes(model.report.total)).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
            Text("used on this device").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if model.isLowOnSpace {
            BWNotice(text: "This device is nearly out of room. Saved walls may be removed by the system to make space.", kind: .warning)
        }
        ForEach(model.report.walls) { wall in
            OfflineWallRow(wall: wall) { removing = wall }
        }
        if model.report.walls.isEmpty {
            Text("No walls are saved yet. Open a wall while you have a connection and it is kept here.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        Button("Clear offline data") { confirmsClear = true }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.report.isEmpty)
        Text("Clearing frees the space now. Your walls download again the next time you open Blocwerk. Unsent ticks and comments are kept.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
    }
}
