import SwiftUI

/// The saved scans, with the button that computes all that still wait.
struct HoldScanListCard: View {
    let library: HoldScanLibrary
    let showsNumbers: Bool

    var body: some View {
        BWCard(title: "Saved scans") {
            if library.items.isEmpty {
                Text("No scans yet.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            if library.isComputing {
                Text("Keep the app open. If you leave it, the model goes on when you come back.")
                    .bwFont(.secondary)
                Button("Stop computing") { library.stop() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            } else if library.canComputeAny {
                Button("Compute all models") { library.computeAll() }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
            ForEach(library.items) { item in
                NavigationLink {
                    HoldScanPage(library: library, id: item.id, showsNumbers: showsNumbers)
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .systemSwipeBack()
                } label: {
                    row(item)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ item: HoldScanItem) -> some View {
        HStack(spacing: BWSpace.xl) {
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(item.record.name).bwFont(.body).foregroundStyle(.bwText)
                Text(item.wayTitle).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Text(HoldSizesText.text(for: item)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Text(HoldScanStatus.text(for: item, in: library)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
    }
}
