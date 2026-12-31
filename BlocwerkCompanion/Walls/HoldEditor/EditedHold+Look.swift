/// Taking over parts of another hold's look, by the rules of the web's `HoldStamp`.
extension EditedHold {
    /// Only the ticked parts are written. Material comes before colour, the kind before the grip type.
    mutating func take(_ parts: Set<LookPart>, of source: EditedHold) {
        // An outlined hold has no size of its own to set.
        if parts.contains(.size), shapePoints == nil {
            radius = source.radius
        }
        if parts.contains(.material) {
            make(of: source.material)
        }
        if parts.contains(.colour) {
            takeColour(of: source)
        }
        if parts.contains(.kind) {
            category = source.category
        }
        // A foothold has no grip type, neither to give nor to take.
        if parts.contains(.gripType), !source.isFoot, !isFoot {
            handType = source.handType
        }
        if parts.contains(.kickboard) {
            isOnKickboard = source.isOnKickboard
        }
        // Only saved holds have a product to give or to take.
        if parts.contains(.product), !isNew, !source.isNew {
            productId = source.productId
            // Several holds of one product are mounted alike; which of the set each is stays its own.
            mount = source.mount ?? mount
        }
    }
}
