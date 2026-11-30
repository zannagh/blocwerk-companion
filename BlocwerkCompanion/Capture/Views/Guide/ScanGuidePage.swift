import SwiftUI

/// "How to scan": the four stages and how to move, each with a drawing. Shown when the scan tool
/// opens, before the camera starts (skippable once it has been read to the end), and as a sheet
/// from the capture screen.
struct ScanGuidePage: View {
    /// Before the camera: the button says start. As a sheet: it says done.
    var isBeforeScan = true
    let onClose: () -> Void

    @AppStorage(ScanGuide.seenKey) private var hasSeen = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xxl) {
                header
                ForEach(ScanGuide.pages) { page in
                    pageCard(page)
                }
                Button(isBeforeScan ? "Start scanning" : "Done", systemImage: isBeforeScan ? "camera" : "checkmark") {
                    hasSeen = true
                    onClose()
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
            .padding(BWSpace.xxl)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Color.bwBg)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("How to scan")
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                Text("Four stages. The app shows which one you are in and moves on by itself; you can skip ahead.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: BWSpace.l)
            if hasSeen || !isBeforeScan {
                Button(isBeforeScan ? "Skip" : "Close") { onClose() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private func pageCard(_ page: ScanGuide.Page) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            GuidePicture(picture: page.picture)
            Text(page.title)
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
            ForEach(page.lines, id: \.self) { line in
                Text(line)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
