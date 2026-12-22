import SwiftUI

/// Debug launch arguments for the panel photos page.
extension DebugLaunch {
    /// `-bwPanelScroll 0.4`: the page opens scrolled this far down (0 to 1).
    static var panelScrollAnchor: UnitPoint? {
        #if DEBUG
        let part = UserDefaults.standard.double(forKey: "bwPanelScroll")
        return part > 0 ? UnitPoint(x: 0.5, y: part) : nil
        #else
        nil
        #endif
    }

    /// `-bwPanelSample question|list|others|clear`: starts the fixtures' wall with its own panel photos as new ones, one
    /// waiting for its question, all but the last answered, or one of another account. True when the question should open.
    @MainActor
    static func addPanelSamples(to model: PanelPhotosModel, source: (any WallDataSource)?, owner: PanelPhotoOwner) async -> Bool {
        #if DEBUG
        guard let mode = UserDefaults.standard.string(forKey: "bwPanelSample"),
              let source, source.cacheIdentity == "fixtures"
        else {
            return false
        }
        model.deleteAll(reader: mode == "others" ? PanelPhotoOwner(accountId: UUID(), keyTag: "other") : owner)
        guard mode != "clear" else {
            return false
        }
        let panels = model.plan?.livePlaces ?? []
        for place in mode == "list" ? panels : Array(panels.suffix(1)) {
            if let sha = place.sha, let data = try? await source.image(wallId: model.wallId, sha: sha, width: 1280) {
                await model.add(data)
            }
            if mode == "list" {
                await model.askNext(source)
                model.choose(place.cell)
                model.confirm()
            }
        }
        if mode == "others" {
            await model.load(source, reader: owner)
        }
        return mode == "question"
        #else
        return false
        #endif
    }
}
