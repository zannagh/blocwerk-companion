#if DEBUG
import Foundation

/// Debug launch arguments for the live view of a hold search.
extension DebugLaunch {
    /// `-bwRecognition normal|nopull|nothing|lost|failed|back|big|huge`: a made-up recognition, on a wall with
    /// `-bwWallFixtures YES -bwWallStanding photo`, in Wall Training with `-bwTrainingSample YES`.
    /// `-bwRecognitionStop <seconds>`: it stands still there.
    static let recognition: RecognitionSample? = UserDefaults.standard.string(forKey: "bwRecognition")
        .flatMap(RecognitionSample.Run.init(rawValue:))
        .map { run in
            let stop = UserDefaults.standard.double(forKey: "bwRecognitionStop")
            return RecognitionSample(run: run, stop: stop > 0 ? stop : nil)
        }
}
#endif
