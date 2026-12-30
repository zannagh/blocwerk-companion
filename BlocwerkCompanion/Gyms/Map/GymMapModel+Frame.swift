import SwiftUI

/// How the map is fitted into its stage.
extension GymMapModel {
    /// The stage has its size, or another one.
    func resize(_ size: CGSize) {
        guard size != stage, size.width > 0, size.height > 0 else {
            return
        }
        stage = size
        frame(animated: false)
    }

    func frameWhole() {
        frame(whole: true)
    }

    /// The open section where one is drawn here, else the whole floor.
    func frame(animated: Bool = true, whole: Bool = false) {
        guard stage.width > 0, let floor else {
            return
        }
        let picked = floor.sections.first { !whole && $0.id == mapOpenId }?.points.map { GymMapGeometry.box($0.map(\.cg)) }
        let insets = freeInsets
        let fitted = GymMapViewport.fit(
            picked?.insetBy(dx: -1.6, dy: -1.6) ?? floor.bounds, in: stage, insets: insets, most: picked == nil ? 60 : 26)
        (home, viewport, isPart) = (fitted, fitted, picked != nil)
        if animated {
            flights += 1
        }
    }
}
