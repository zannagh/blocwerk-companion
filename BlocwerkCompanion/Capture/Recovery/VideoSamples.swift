import AVFoundation

/// The frames that are really in a video file, as a decoder gets them out.
enum VideoSamples {
    /// The time of each stored frame in seconds from the file's start, in order. Nil when the file cannot be read, or
    /// not to its last frame: that may work later, and says nothing about what the file holds.
    ///
    /// Counts what is stored, not how long the track is: a track ends one frame after its last one starts, which is when
    /// the next frame was taken, whether the file has it or not.
    static func times(of url: URL) async -> [TimeInterval]? {
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let parts = try? await track.load(.segments),
              let cursor = track.makeSampleCursorAtFirstSampleInDecodeOrder(),
              let last = track.makeSampleCursorAtLastSampleInDecodeOrder()
        else {
            return nil
        }
        var times = [cursor.presentationTimeStamp.seconds]
        while cursor.stepInDecodeOrder(byCount: 1) == 1 {
            times.append(cursor.presentationTimeStamp.seconds)
        }
        // The recorder writes frames in order, so the last one stored is the latest.
        guard cursor.presentationTimeStamp == last.presentationTimeStamp, times.allSatisfy(\.isFinite) else {
            return nil
        }
        // Stored times count from the first frame. When that came after the file's start, an empty part says how long.
        let late = parts.first { !$0.isEmpty }?.timeMapping.target.start.seconds ?? 0
        return times.map { $0 + (late.isFinite ? late : 0) }
    }
}
