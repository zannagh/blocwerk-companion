import SwiftUI

/// Scans one hold, computes its 3D model on the iPhone and shares it. Nothing is sent to an instance.
struct HoldScanView: View {
    /// Shared, so a computation goes on when the page is left.
    private let library = HoldScanLibrary.shared
    @State private var capturing: HoldScanItem?
    /// Administrators see Apple's guide on the wall, to compare it with the app's own, and the numbers of a scan.
    @State private var isAdmin = false
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        BWPage {
            BWBackTitle(title: "Scan a hold")
            BWCard(title: "New scan") {
                if Self.canCapture, HoldScanLibrary.isSupported {
                    newScan
                } else {
                    BWNotice(
                        text: "Scanning a hold needs the LiDAR scanner, which Pro iPhones have from the 12 Pro on. "
                            + "This device cannot do it. Saved scans can still be opened and shared.",
                        kind: .warning)
                }
            }
            HoldScanListCard(library: library, showsNumbers: isAdmin)
        }
        .bwTopBar()
        .task {
            DebugLaunch.writeScanLinkSample()
            library.reload()
            if HoldScanLibrary.isSupported {
                library.resume()
            }
            library.closeOlderModels()
        }
        .task { await PackageArchiver.removeStaleArchives() }
        .task(id: instances.active) {
            isAdmin = (try? await ProfileServices.current(instances: instances)?.profile())?.isAdmin ?? false
        }
        .fullScreenCover(item: $capturing) { item in
            HoldCaptureCover(item: item) { close(item) }
        }
        .alert("That did not work", isPresented: Binding(
            get: { library.errorMessage != nil }, set: { if !$0 { library.errorMessage = nil } })
        ) {
            Button("OK") {}
        } message: {
            Text(library.errorMessage ?? "")
        }
    }

    /// Whether this iPhone can scan a hold. Without it there is no entry on the Tools page.
    static var canCapture: Bool {
        DebugLaunch.showsHoldScan
            || AppleHoldCapture.isSupported && HoldGuide.isSupported && HoldScanLibrary.isSupported
    }

    @ViewBuilder
    private var newScan: some View {
        help
        if library.isComputing {
            BWNotice(text: "A model is being computed. Scan the next hold after it, or stop it below.", kind: .info)
        } else if let problem = HoldScanStore.missingRoom(for: "Scanning a hold") {
            BWNotice(text: problem, kind: .warning)
        } else {
            Button("Loose on a table") { start(.looseObject) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            Button("On the wall") { start(.wallGuide) }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            if isAdmin {
                Button("On the wall, Apple's guide") { start(.wallArea) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                Text("Only administrators see Apple's guide. Scan the same hold with both to compare them.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }

    private var help: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Move slowly round the hold. The iPhone takes the pictures by itself and makes a 3D model of them.")
            Text("Good, even light helps. A hold in one plain colour is harder; chalk marks on it help.")
            Text("Pictures and models stay on this iPhone until you share or delete them; linking a scan to a hold "
                + "sends its model. The iPhone's backup leaves them out.")
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwTextSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func start(_ way: HoldScanWay) {
        capturing = library.create(way)
    }

    private func close(_ item: HoldScanItem) {
        capturing = nil
        // Left before the first picture: there is nothing to keep.
        if item.folder.pictureCount == 0 {
            library.delete(item)
        } else {
            library.reload()
        }
    }
}
