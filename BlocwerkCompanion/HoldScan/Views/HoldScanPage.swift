import SwiftUI

/// One saved scan: the model to turn, what to do with it, and for administrators the times and numbers.
struct HoldScanPage: View {
    let library: HoldScanLibrary
    let id: UUID
    let showsNumbers: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var asksToDelete = false

    var body: some View {
        BWPage {
            if let item = library.item(id) {
                BWBackTitle(title: item.record.name)
                model(item)
                if library.progress?.id == id || library.waiting.contains(id) {
                    Text("Share and delete come back when the model is done.")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                } else {
                    use(item)
                    change(item)
                }
                if showsNumbers {
                    numbers(item)
                }
            }
        }
        .bwTopBar()
    }

    @ViewBuilder
    private func model(_ item: HoldScanItem) -> some View {
        BWCard(title: item.wayTitle) {
            Text(HoldSizesText.text(for: item))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if item.hasModel {
                HoldModelView(url: item.shownModel)
                Text("Drag to turn it, pinch to come closer.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if let result = item.record.result {
                    line("Size", HoldTimesText.size(of: result))
                }
                if let warning = item.record.result.flatMap(HoldCutText.warning) {
                    BWNotice(text: warning, kind: .warning)
                }
                if item.record.result?.closed == false {
                    BWNotice(text: "This model is still open: it could not be closed cleanly.", kind: .warning)
                }
                if item.hasOtherShape, library.progress?.id != id, !library.waiting.contains(id) {
                    changeShape(item)
                } else if item.record.link?.isOfOlderShape == true {
                    keepsSentShape
                }
            } else {
                Text(HoldScanStatus.text(for: item, in: library)).bwFont(.body)
            }
            if let progress = library.progress, progress.id == id {
                ProgressView(value: min(max(progress.fraction, 0), 1))
                    .accessibilityLabel(progress.step.title)
            }
            if case .failed(let reason) = item.record.state {
                BWNotice(text: reason, kind: .danger)
            }
            if let problem = item.record.problem {
                BWNotice(text: problem, kind: .warning)
            }
        }
    }

    @ViewBuilder
    private func changeShape(_ item: HoldScanItem) -> some View {
        let isPutBack = item.record.result?.keepsPart == true
        Button(isPutBack ? "Cut it off again" : "Keep the part that was cut off") { library.changeShape(of: id) }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        if item.record.link != nil {
            keepsSentShape
        }
    }

    private var keepsSentShape: some View {
        Text("The hold it is linked to keeps the shape you sent. Link again to send this one.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
    }

    @ViewBuilder
    private func numbers(_ item: HoldScanItem) -> some View {
        if !item.record.times.isEmpty {
            BWCard(title: "Times") {
                ForEach(item.record.times, id: \.step) { time in
                    line(time.step.title, HoldTimesText.seconds(time.seconds))
                }
                line("Together", HoldTimesText.seconds(item.record.times.total))
            }
        }
        if let result = item.record.result {
            BWCard(title: "Numbers") {
                ForEach(HoldTimesText.numbers(of: result), id: \.title) { number in
                    line(number.title, number.value)
                }
            }
        }
        // Also of a computation that failed or ended the app.
        let memory = HoldTimesText.memory(of: item.record)
        if !memory.isEmpty {
            BWCard(title: "Memory") {
                ForEach(memory, id: \.title) { number in
                    line(number.title, number.value)
                }
            }
        }
    }

    private func line(_ title: String, _ value: String) -> some View {
        LabeledContent(title) {
            Text(value).monospacedDigit()
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
    }

    /// What the scan is for, with its link to a hold first.
    private func use(_ item: HoldScanItem) -> some View {
        BWCard(title: "Use this scan") {
            ScanLinkControls(library: library, item: item)
            if item.hasModel {
                HoldScanShareButton(item: item, content: .model)
            }
            if item.record.picturesAway == nil {
                Text("The whole scan is for computing a finer model on a Mac. It has all pictures, which may show the "
                    + "room, with depth and camera places, the iPhone's model, the iOS version and the times.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                HoldScanShareButton(item: item, content: .everything)
            } else {
                Text("The pictures of this scan were deleted, so its model cannot be computed again.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }

    private func change(_ item: HoldScanItem) -> some View {
        BWCard {
            if item.canCompute, HoldScanLibrary.isSupported {
                Button(item.hasModel ? "Compute again" : "Compute the model") { library.compute([id]) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            if library.canDeletePictures(of: id) {
                HoldScanPicturesButton(library: library, item: item)
            }
            Button("Delete the scan", role: .destructive) { asksToDelete = true }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                .confirmationDialog(
                    item.record.picturesAway == nil
                        ? "Delete this scan with its pictures and model?" : "Delete this scan with its model?",
                    isPresented: $asksToDelete,
                    titleVisibility: .visible
                ) {
                    Button("Delete the scan", role: .destructive) {
                        dismiss()
                        library.delete(item)
                    }
                } message: {
                    if let stays = ScanLinkText.staysAfterDelete(item.record) {
                        Text(stays)
                    }
                }
        }
    }
}
