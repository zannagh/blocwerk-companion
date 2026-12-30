#if DEBUG
import Foundation

/// Debug launch arguments for the live view of a hold search.
extension DebugLaunch {
    /// `-bwRecognition normal|nopull|nothing|lost|failed|back|late|big|huge`: a made-up recognition, on a wall with
    /// `-bwWallFixtures YES -bwWallStanding photo`, in Wall Training with `-bwTrainingSample YES`.
    /// `-bwRecognitionStop <seconds>`: it stands still there.
    /// `-bwRecognitionFolder <path>`: on a real photo, `wall.jpg`, with what was found on it, `holds.txt`.
    static let recognition: RecognitionSample? = UserDefaults.standard.string(forKey: "bwRecognition")
        .flatMap(RecognitionSample.Run.init(rawValue:))
        .map { run in
            let stop = UserDefaults.standard.double(forKey: "bwRecognitionStop")
            let folder = UserDefaults.standard.string(forKey: "bwRecognitionFolder").map { URL(filePath: $0) }
            return RecognitionSample(run: run, stop: stop > 0 ? stop : nil, folder: folder)
        }
}
#endif
