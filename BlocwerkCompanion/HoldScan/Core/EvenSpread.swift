extension Array {
    /// At most `most` elements, spread evenly in their order, with the first and the last. All of them when nil.
    func spread(atMost most: Int?) -> [Element] {
        guard let most, most > 1, count > most else {
            return self
        }
        return (0..<most).map { self[($0 * (count - 1) + (most - 1) / 2) / (most - 1)] }
    }
}
