import UIKit

/// The picked hold's name goes along with it, unlike the others' on their layer.
extension HoldStageView {
    func showPickedName(_ viewport: StageViewport) {
        guard state.showsNames, let hold = state.picked, let name = hold.name else {
            pickedName.isHidden = true
            return
        }
        if drawnName != name {
            drawnName = name
            pickedName.image = HoldNames.image(name)
        }
        let box = HoldOutline.path(hold, in: viewport.size).offsetBy(dx: viewport.origin.x, dy: viewport.origin.y).boundingRect
        pickedName.frame = HoldNames.frame(HoldNames.size(name), above: box)
        pickedName.isHidden = false
    }
}
