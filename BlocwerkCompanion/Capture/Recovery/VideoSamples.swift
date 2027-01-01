import AVFoundation

/// The frames that are really in a video file, as a decoder gets them out.
enum VideoSamples {
    /// The time of each stored frame in seconds from the file's start, in order; nil when the file cannot be read.
    ///
    /// Counts what is stored, not how long the track is: a track ends one frame after its last one starts, which is when
    /// the next frame was taken, whether the file has it or not.
    static func times(of url: URL) async -> [TimeInterval]? {
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let cursor = track.makeSampleCursorAtFirstSampleInDecodeOrder()
        else {
            return nil
        }
        var times = [cursor.presentationTimeStamp.seconds]
        while cursor.stepInDecodeOrder(byCount: 1) == 1 {
            times.append(cursor.presentationTimeStamp.seconds)
        }
        return times.sorted()
    }
}
