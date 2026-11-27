/// A 10 cm cell of the wall box (box coordinates divided by the patch size, rounded down).
struct PatchKey: Hashable, Sendable {
    var x: Int32
    var y: Int32
    var z: Int32
}
