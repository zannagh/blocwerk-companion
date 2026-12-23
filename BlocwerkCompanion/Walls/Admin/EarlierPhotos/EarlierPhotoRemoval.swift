/// What a removal could not reach (`DELETE …/earlier-photos/{kind}/{id}`).
struct EarlierPhotoRemoval: Decodable, Equatable, Sendable {
    /// It came with an iPhone scan, and which of the scan's own photos it is, is not clear. Nil when the photo
    /// was removed before: not known.
    let scanOriginalStays: Bool?
}
