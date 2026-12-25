import AVFoundation

/// Encodes camera frames to HEVC.
///
/// `@unchecked Sendable`: it has one user at a time. The recorder actor appends frames, then
/// hands a finished piece to a task that only closes it and never touches it again.
final class VideoWriter: VideoEncoding, @unchecked Sendable {
    /// Bits per second at 4K30 (30 Mbit/s HEVC, about 225 MB a minute): the video is the only
    /// source of imagery, and HEVC keeps the detail at this rate for a 30 minute scan.
    static let bitRate = 30_000_000

    private let writer: AVAssetWriter
    private let input: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor

    init(url: URL, width: Int, height: Int) throws {
        writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        // Fragments keep the file readable if the app ends before the recording is closed.
        writer.movieFragmentInterval = CMTime(seconds: 5, preferredTimescale: 600)
        input = AVAssetWriterInput(
            mediaType: .video, outputSettings: Self.settings(width: width, height: height))
        input.expectsMediaDataInRealTime = true
        adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        guard writer.startWriting() else {
            throw Self.failure(of: writer)
        }
        writer.startSession(atSourceTime: .zero)
    }

    /// False when the encoder is busy and the frame has to be dropped. Throws once the writer
    /// has failed.
    func isReady() throws -> Bool {
        guard writer.status == .writing else {
            throw Self.failure(of: writer)
        }
        return input.isReadyForMoreMediaData
    }

    /// Only call after `isReady()` returned true.
    func append(_ image: CameraImage, at seconds: TimeInterval) throws {
        let time = CMTime(seconds: seconds, preferredTimescale: 1_000_000)
        guard adaptor.append(image.pixelBuffer, withPresentationTime: time) else {
            throw Self.failure(of: writer)
        }
    }

    /// A writer that already failed is left alone: finishing it would raise an exception, and
    /// cancelling it would delete what is on disk.
    func finish() async throws {
        guard writer.status == .writing else {
            throw Self.failure(of: writer)
        }
        input.markAsFinished()
        await withCheckedContinuation { continuation in
            writer.finishWriting { continuation.resume() }
        }
        guard writer.status == .completed else {
            throw Self.failure(of: writer)
        }
    }

    private static func settings(width: Int, height: Int) -> [String: Any] {
        [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: bitRate,
                // One sync frame per second makes picking frames on the server cheap.
                AVVideoMaxKeyFrameIntervalDurationKey: 1,
                // Keeps file order equal to capture order.
                AVVideoAllowFrameReorderingKey: false,
            ],
        ]
    }

    private static func failure(of writer: AVAssetWriter) -> RecordingError {
        .videoFailed(writer.error?.localizedDescription ?? "")
    }
}
