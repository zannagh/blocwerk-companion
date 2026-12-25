import Foundation

/// The heat map as a layer of the editor.
extension HoldEditorSession {
    /// Nil while it is off, and while the boulders are not known.
    var heat: HoldHeat? {
        guard layers.heat, let uses = model.uses else {
            return nil
        }
        let points = countedHolds.compactMap { hold -> HoldHeat.Point? in
            guard let count = hold.uses(in: uses), count > 0 else {
                return nil
            }
            return HoldHeat.Point(x: hold.x, y: hold.y, radius: hold.radius, count: count)
        }
        return HoldHeat(points: points, max: uses.most)
    }

    /// Switched on, it reads the boulders again if they could not be read.
    func showHeat(_ isOn: Bool) {
        layers.heat = isOn
        usageRequests += isOn ? 1 : 0
    }
}
