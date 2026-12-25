/// The body of a border save: the whole line, so that sending it again changes nothing.
struct WallBorderRequest: Encodable, Equatable, Sendable {
    let points: [DocumentPoint]
}
