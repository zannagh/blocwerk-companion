import Foundation

/// Rebuilds the segments of an interrupted package from its frames and the video pieces on disk.
///
/// A piece holds the first of the frames listed for it, without a gap; a piece cut off by the app ending, or by a failed
/// writer, lacks the last few seconds. Anything else is not explained by that (a file that cannot be read now, a count
/// or times that do not fit): then nothing is rebuilt, so that no frame is given up for a read that failed once.
struct SegmentRebuilder: Sendable {
    /// Why nothing was rebuilt: the piece that does not fit its frames.
    struct Unexplained: Error, Equatable {
        var file: String
    }

    /// The writer puts a fragment on disk every 5 s, and takes a moment for it.
    static let longestLoss: TimeInterval = 7

    let package: PackageWriter
    /// The manifest's segments as last saved: at the first frame, then at each pause.
    var saved: [CaptureSegment]
    /// The recorder's piece length: a new piece started with the first frame this far past the
    /// piece's start.
    var pieceDuration: TimeInterval = 60
    var framesPerSecond = 30
    /// The most frames a cut-off piece may lose.
    var mostLost = Int.max

    private struct Piece {
        var video: VideoPiece
        var frames: [IndexedFrame]
        /// How many of the segment's frames were listed for it.
        var listed: Int
    }

    /// The segments with the pieces that hold frames, and those frames in recording order.
    func rebuild(_ frames: [IndexedFrame]) async throws -> (segments: [CaptureSegment], frames: [IndexedFrame]) {
        var segments: [CaptureSegment] = []
        var kept: [IndexedFrame] = []
        let ids = Set(frames.map(\.frame.segment)).sorted()
        for id in ids {
            let members = frames.filter { $0.frame.segment == id }
            if let segment = try await rebuild(segment: id, members) {
                segments.append(segment.0)
                kept.append(contentsOf: segment.1)
            }
        }
        return (segments, kept.sorted { $0.index < $1.index })
    }

    private func rebuild(
        segment id: Int, _ frames: [IndexedFrame]
    ) async throws -> (CaptureSegment, [IndexedFrame])? {
        let earlier = saved.first { $0.id == id }
        let known = earlier?.videos ?? []
        var rest = frames[...]
        var pieces: [Piece] = []
        var number = 0
        while !rest.isEmpty {
            let name = number < known.count ? known[number].file : CaptureRecorder.videoName(segment: id, piece: number)
            let next = number + 1 < known.count ? known[number + 1].startTime : nil
            let start = number < known.count ? known[number].startTime : nil
            number += 1
            if let next, let first = rest.first, first.frame.t >= next {
                continue
            }
            let piece = try await piece(name, start: start, next: next, of: rest)
            rest = rest.dropFirst(piece.listed)
            pieces.append(piece)
        }
        pieces.removeAll(where: \.frames.isEmpty)
        let kept = pieces.flatMap(\.frames)
        guard let first = kept.first?.frame, let last = kept.last?.frame, let opened = pieces.first?.video else {
            return nil
        }
        // A segment of one frame lasts one frame interval, as the recorder closes it.
        let end = last.t > first.t ? last.t : first.t + 1 / Double(framesPerSecond)
        let lock = earlier?.exposureLock
            ?? ExposureLock(.unlocked(from: first.camera), at: first.t, withFlags: true)
        let segment = CaptureSegment(
            id: id, startTime: min(first.t, opened.startTime), endTime: end, videos: pieces.map(\.video),
            exposureLock: lock)
        return (segment, kept)
    }

    /// The next piece of a segment, with the frames it holds of those not yet given to an earlier one.
    private func piece(
        _ name: String, start saved: TimeInterval?, next: TimeInterval?, of rest: ArraySlice<IndexedFrame>
    ) async throws -> Piece {
        let state = try VideoFileState.of(package.url(name))
        let stored = state == .noIndex ? [] : await VideoSamples.times(of: package.url(name))
        guard let times = stored, let first = rest.first?.frame.t else {
            throw Unexplained(file: name)
        }
        // A file counts from the moment it was opened. Its first frame may have come later: the encoder can refuse the
        // ones before it, which are in no list.
        let start = saved ?? first - (times.first ?? 0)
        // The file rounds its times to less than 2 ms; a start taken from them is that exact.
        let length = pieceDuration - (saved == nil && times.first ?? 0 > 0 ? 0.002 : 0)
        let listed = rest.prefix { entry in
            next.map { entry.frame.t < $0 } ?? (entry.frame.t - start < length)
        }
        guard isExplained(listed, times, state) else {
            throw Unexplained(file: name)
        }
        return Piece(
            video: VideoPiece(file: name, startTime: start), frames: Array(listed.prefix(times.count)),
            listed: listed.count)
    }

    private func isExplained(_ listed: ArraySlice<IndexedFrame>, _ times: [TimeInterval], _ state: VideoFileState) -> Bool {
        let lost = listed.count - times.count
        guard let first = listed.first?.frame.t, let last = listed.last?.frame.t, lost >= 0 else {
            return false
        }
        let slack = 0.5 / Double(framesPerSecond)
        let fits = zip(listed, times).allSatisfy { abs(($0.frame.t - first) - ($1 - times[0])) <= slack }
        guard lost > 0 else {
            return fits
        }
        let lastKept = listed.prefix(times.count).last?.frame.t ?? first
        return fits && state != .closed && lost <= mostLost && last - lastKept <= Self.longestLoss
    }
}
