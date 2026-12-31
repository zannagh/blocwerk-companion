/// Where a saved scan stands, in a few words.
@MainActor
enum HoldScanStatus {
    static func text(for item: HoldScanItem, in library: HoldScanLibrary) -> String {
        if let progress = library.progress, progress.id == item.id {
            return "\(progress.step.title), \(Int(progress.fraction * 100)) %"
        }
        if library.waiting.contains(item.id) {
            return "\(item.pictures) pictures, waits its turn"
        }
        return switch item.record.state {
        case .capturing, .captured:
            item.canCompute
                ? "\(item.pictures) pictures, no model yet" : "\(item.pictures) pictures, too few for a model"
        case .computed: "Model ready"
        case .failed: "\(item.pictures) pictures, no model came out"
        }
    }
}
