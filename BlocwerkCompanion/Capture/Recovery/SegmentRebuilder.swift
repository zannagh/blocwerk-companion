import Foundation

/// Rebuilds the segments of an interrupted package from its frames and the video pieces on
/// disk. A frame stays only when its piece can be read and holds it.
struct SegmentRebuilder: Sendable {
    let package: PackageWriter
    /// The manifest's segments as last saved: at the first frame, then at each pause.
    var saved: [CaptureSegment]
    /// The recorder's piece length: a new piece started with the first frame this far past the
    /// piece's start.
    var pieceDuration: TimeInterval = 60
    var framesPerSecond = 30

    /// The segments with the pieces that hold frames, and those frames in recording order.
    func rebuild(_ frames: [IndexedFrame]) async -> (segments: [CaptureSegment], frames: [IndexedFrame]) {
        var segments: [CaptureSegment] = []
        var kept: [IndexedFrame] = []
        let ids = Set(frames.map(\.frame.segment)).sorted()
        for id in ids {
            let members = frames.filter { $0.frame.segment == id }
            if let segment = await rebuild(segment: id, members) {
                segments.append(segment.0)
                kept.append(contentsOf: segment.1)
            }
        }
        return (segments, kept.sorted { $0.index < $1.index })
    }

    private func rebuild(segment id: Int, _ frames: [IndexedFrame]) async -> (CaptureSegment, [IndexedFrame])? {
        let earlier = saved.first { $0.id == id }
        let listed = listedPieces(segment: id, known: earlier?.videos ?? [], frames: frames)
        var pieces: [VideoPiece] = []
        var kept: [IndexedFrame] = []
        for (number, piece) in listed.enumerated() {
            let end = number + 1 < listed.count ? listed[number + 1].startTime : .infinity
            guard package.size(piece.file) > 0, let times = await VideoSamples.times(of: package.url(piece.file)) else {
                continue
            }
            let inPiece = stored(frames.filter { $0.frame.t >= piece.startTime && $0.frame.t < end }, piece, at: times)
            if !inPiece.isEmpty {
                pieces.append(piece)
                kept.append(contentsOf: inPiece)
            }
        }
        guard let first = kept.first?.frame, let last = kept.last?.frame else {
            return nil
        }
        // A segment of one frame lasts one frame interval, as the recorder closes it.
        let end = last.t > first.t ? last.t : first.t + 1 / Double(framesPerSecond)
        let lock = earlier?.exposureLock
            ?? ExposureLock(.unlocked(from: first.camera), at: first.t, withFlags: true)
        return (CaptureSegment(id: id, startTime: first.t, endTime: end, videos: pieces, exposureLock: lock), kept)
    }

    /// The saved pieces, then where the recorder cut the rest: at the first frame a piece length
    /// past the last start.
    private func listedPieces(segment id: Int, known: [VideoPiece], frames: [IndexedFrame]) -> [VideoPiece] {
        var pieces = known
        for frame in frames {
            if let last = pieces.last, frame.frame.t - last.startTime < pieceDuration {
                continue
            }
            let name = CaptureRecorder.videoName(segment: id, piece: pieces.count)
            pieces.append(VideoPiece(file: name, startTime: frame.frame.t))
        }
        return pieces
    }

    /// The frames the video holds: one for each stored time. A piece cut off by the app ending, or
    /// by a failed writer, keeps what reached disk: the writer flushes a fragment every 5 s.
    private func stored(_ frames: [IndexedFrame], _ piece: VideoPiece, at times: [TimeInterval]) -> [IndexedFrame] {
        // The file rounds its times to less than 2 ms; frames are far further apart.
        let slack = 0.5 / Double(framesPerSecond)
        var next = 0
        return frames.filter { frame in
            let time = frame.frame.t - piece.startTime
            while next < times.count, times[next] < time - slack {
                next += 1
            }
            guard next < times.count, times[next] <= time + slack else {
                return false
            }
            next += 1
            return true
        }
    }
}
