import AVFoundation
import AVKit
import SwiftUI

/// The system player over one asset. The headers go on every request of the asset, so an HLS playlist's relative
/// segment and variant URLs are signed with the key too.
struct BetaPlayer: UIViewControllerRepresentable {
    let playback: BetaPlayback

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        // Playback category: a clip plays with the mute switch on, as a video does everywhere else.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(playerItem: AVPlayerItem(asset: Self.asset(for: playback)))
        controller.player?.play()
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: ()) {
        controller.player?.pause()
        controller.player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    static func asset(for playback: BetaPlayback) -> AVURLAsset {
        var options: [String: Any] = ["AVURLAssetHTTPHeaderFieldsKey": playback.headers]
        if playback.sendsNoCookies {
            options["AVURLAssetHTTPCookiesKey"] = [HTTPCookie]()
        }
        return AVURLAsset(url: playback.url, options: options)
    }
}
