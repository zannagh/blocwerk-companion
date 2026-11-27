/// One rendered frame of the mock scan, ready for the recorder and the coverage helper.
struct MockFrame: Sendable {
    var sample: FrameSample
    var coverage: CoverageFrame
}
