/// How often a made-up download was asked for.
actor ProductModelCallCounter {
    private var count = 0

    func next() -> Int {
        count += 1
        return count
    }
}
