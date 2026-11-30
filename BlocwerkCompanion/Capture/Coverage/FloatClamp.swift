extension Float {
    var clampedToUnit: Float {
        Swift.min(Swift.max(self, -1), 1)
    }
}
