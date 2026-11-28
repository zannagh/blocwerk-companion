import AVKit
import SwiftUI

/// The system player over one asset. The headers go on every request of the asset, so an HLS playlist's relative
/// segment and variant URLs are signed with the key too.
struct BetaPlayer: UIViewControllerRepresentable {
    let playback: BetaPlayback

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(playerItem: AVPlayerItem(asset: Self.asset(for: playback)))
        controller.player?.play()
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: ()) {
        controller.player?.pause()
        controller.player = nil
    }

    static func asset(for playback: BetaPlayback) -> AVURLAsset {
        AVURLAsset(url: playback.url, options: ["AVURLAssetHTTPHeaderFieldsKey": playback.headers])
    }
}
