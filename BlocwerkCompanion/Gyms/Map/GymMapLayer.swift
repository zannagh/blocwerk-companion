/// What a floor is painted in, the lowest first.
enum GymMapLayer: CaseIterable, Sendable {
    case floor, mats, sections, climbing, stairs, outline, walls, open, dots, words
}
