/// One part of a hold that is edited, sent and compared by itself.
struct HoldPart: Sendable {
    let isSame: @Sendable (EditedHold, EditedHold) -> Bool
    let copy: @Sendable (_ from: EditedHold, _ onto: inout EditedHold) -> Void

    static let all = [
        HoldPart(isSame: { ($0.x, $0.y, $0.radius) == ($1.x, $1.y, $1.radius) }, copy: {
            ($1.x, $1.y, $1.radius) = ($0.x, $0.y, $0.radius)
        }),
        HoldPart(isSame: { $0.colour == $1.colour }, copy: { $1.colour = $0.colour }),
        HoldPart(isSame: { $0.outline == $1.outline }, copy: { $1.outline = $0.outline }),
        HoldPart(isSame: { $0.name == $1.name }, copy: { $1.name = $0.name }),
        HoldPart(isSame: { $0.category == $1.category }, copy: { $1.category = $0.category }),
        HoldPart(isSame: { $0.material == $1.material }, copy: { $1.material = $0.material }),
        HoldPart(isSame: { $0.handType == $1.handType }, copy: { $1.handType = $0.handType }),
        HoldPart(isSame: { $0.base == $1.base }, copy: { $1.base = $0.base }),
        HoldPart(isSame: { $0.pull == $1.pull }, copy: { $1.pull = $0.pull }),
        HoldPart(isSame: { $0.squeeze == $1.squeeze }, copy: { $1.squeeze = $0.squeeze }),
        HoldPart(isSame: { $0.productId == $1.productId }, copy: { $1.productId = $0.productId }),
        // After the product, which drops them when it changes.
        HoldPart(isSame: { $0.setMemberId == $1.setMemberId }, copy: { $1.setMemberId = $0.setMemberId }),
        HoldPart(isSame: { $0.mount == $1.mount }, copy: { $1.mount = $0.mount }),
        HoldPart(isSame: { $0.isOnKickboard == $1.isOnKickboard }, copy: { $1.isOnKickboard = $0.isOnKickboard }),
    ]
}
