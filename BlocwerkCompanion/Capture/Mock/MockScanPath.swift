import simd

extension MockCameraPath {
    /// Where the camera waits before recording: far enough to see the whole wall.
    /// Aimed low, so the wall shows above the panel at the bottom of the screen.
    static let overviewPosition = SIMD3<Float>(0.2, 1.6, 1.9)
    static let overviewTarget = SIMD3<Float>(0.2, 0.3, -2)
    static let overview = CameraPose.lookAt(from: overviewPosition, to: overviewTarget)

    /// A person filming the wall: first standing about 1.5 m back with the phone at 1.2–1.8 m,
    /// facing the wall and turning a little left and right; then crouching for the bottom and
    /// holding the phone up for the top (the frontal view the coverage rules need there); then
    /// passes under the overhang looking up into it.
    static func standard(framesPerSecond: Double = 10) -> MockCameraPath {
        let sweeps = MockSweeps.standing() + MockSweeps.lowAndHigh() + MockSweeps.overhang() + MockSweeps.sides()
        let first = PathLeg(
            from: overviewPosition, to: sweeps[0].from, lookFrom: overviewTarget, lookTo: sweeps[0].lookFrom,
            duration: 2.5)
        var legs = [first]
        for (index, sweep) in sweeps.enumerated() {
            if index > 0 {
                legs.append(.move(from: sweeps[index - 1], to: sweep))
            }
            legs.append(sweep)
        }
        return MockCameraPath(legs: legs, framesPerSecond: framesPerSecond)
    }
}
