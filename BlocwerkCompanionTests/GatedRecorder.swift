@testable import Blocwerk

/// A recorder that takes no frame until the gate opens, like a slow disk.
actor GatedRecorder: FrameRecording {
    private(set) var recorded: [Double] = []
    private(set) var isHolding = false
    private var gate: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false
    private let writes: Bool

    init(writes: Bool = true) {
        self.writes = writes
    }

    var stats: RecordingStats { RecordingStats(frameCount: recorded.count) }

    func record(_ sample: FrameSample) async throws -> Bool {
        if !isOpen {
            isHolding = true
            await withCheckedContinuation { gate.append($0) }
        }
        recorded.append(sample.timestamp)
        return writes
    }

    func noteDroppedFrames(_ count: Int) {}

    func open() {
        isOpen = true
        gate.forEach { $0.resume() }
        gate = []
    }
}
