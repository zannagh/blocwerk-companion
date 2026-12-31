/// What "Copy look" can take from a hold, in the order of its menu.
enum LookPart: CaseIterable, Sendable {
    case size, colour, material, kind, gripType, kickboard, product

    var title: String {
        switch self {
        case .size: "Size"
        case .colour: "Colour"
        case .material: "Material"
        case .kind: "Kind (hand or foot)"
        case .gripType: "Grip type"
        case .kickboard: "Kickboard"
        case .product: "Product and mounting"
        }
    }
}
