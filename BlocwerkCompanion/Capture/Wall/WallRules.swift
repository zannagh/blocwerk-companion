/// The numbers of the wall model: which parts of the mesh are the wall.
enum WallRules {
    /// A region at least this large, in square metres, is a wall surface of its own.
    static let surfaceArea: Float = 0.3
    /// Surface further than this from every wall surface, in metres, is not wall: gear, people,
    /// the room behind. Holds and volumes are closer.
    static let reach: Float = 0.6
    /// A small piece counts only while its normal is within about 100° of its surface's: faces
    /// turned further back cannot be filmed from the room.
    static let facingRoomCosine: Float = -0.17
    /// Side walls count up to this angle between their normal and the main wall's, in degrees.
    static let maximumDegrees: Float = 100
    /// A normal with more height than this faces up: the floor, mats, tops.
    static let facingUpAbove: Float = 0.75
    /// A normal with less height than this is horizontal and facing down: a roof or the ceiling.
    static let horizontalBelow: Float = -0.9
    /// A downward surface starting this far above the highest phone is the ceiling, in metres; a
    /// roof on the wall starts lower.
    static let ceilingAbovePhone: Float = 1.5
    /// Without a phone height: a downward surface this close to the wall's top or above it is
    /// the ceiling, in metres.
    static let ceilingMargin: Float = 0.1
    /// Small pieces this close above the floor are clutter on the mats, in metres.
    static let aboveFloor: Float = 0.15
    /// Near the floor, a normal with more height than this is the floor's edge, not wall.
    static let floorEdgeAbove: Float = 0.5
    /// Small pieces this far above the wall's top are the ceiling, in metres.
    static let aboveTop: Float = 0.05
    /// A region below the floor by more than this is an echo, not wall, in metres.
    static let belowFloor: Float = 0.2
    /// An up-facing region at least this large, below the lowest camera, is the floor.
    static let floorArea: Float = 1
    /// Connected pieces smaller than this, in square metres, are dropped.
    static let isolatedArea: Float = 0.25
}
