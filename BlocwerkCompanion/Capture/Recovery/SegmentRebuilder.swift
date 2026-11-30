import AVFoundation

/// Rebuilds the segments of an interrupted package from its frames and the video pieces on
/// disk. A frame stays only when its piece can be read and reaches its time.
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
        let starts = pieceStarts(known: earlier?.videos.map(\.startTime) ?? [], frames: frames)
        var pieces: [VideoPiece] = []
        var kept: [IndexedFrame] = []
        for (number, start) in starts.enumerated() {
            let end = number + 1 < starts.count ? starts[number + 1] : .infinity
            let name = CaptureRecorder.videoName(segment: id, piece: number)
            guard let length = await duration(of: name) else {
                continue
            }
            // A millisecond of slack for the last frame, whose duration may not be stored.
            let inPiece = frames.filter {
                $0.frame.t >= start && $0.frame.t < end && $0.frame.t - start <= length + 0.001
            }
            if !inPiece.isEmpty {
                pieces.append(VideoPiece(file: name, startTime: start))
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

    /// The saved pieces' starts, then where the recorder cut the rest: at the first frame a
    /// piece length past the last start.
    private func pieceStarts(known: [TimeInterval], frames: [IndexedFrame]) -> [TimeInterval] {
        var starts = known
        for frame in frames {
            guard let last = starts.last else {
                starts.append(frame.frame.t)
                continue
            }
            if frame.frame.t - last >= pieceDuration {
                starts.append(frame.frame.t)
            }
        }
        return starts
    }

    /// Seconds of video in the piece; nil when it is missing or cannot be read. A piece cut off
    /// by the app ending keeps what reached disk: the writer flushes a fragment every 5 s.
    private func duration(of name: String) async -> TimeInterval? {
        let url = package.url(name)
        guard package.size(name) > 0 else {
            return nil
        }
        let asset = AVURLAsset(url: url)
        guard let tracks = try? await asset.loadTracks(withMediaType: .video), let track = tracks.first,
              let range = try? await track.load(.timeRange), range.duration.isNumeric
        else {
            return nil
        }
        let seconds = range.end.seconds
        return seconds > 0 ? seconds : nil
    }
}
