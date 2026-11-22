import AVFoundation
import SwiftUI
import UIKit

/// Plays a local video in an `AVPlayerLayer`, optionally looping and muted.
struct VideoPlayerView: UIViewRepresentable {
    let url: URL
    let loop: Bool
    let muted: Bool
    let fit: ContentFit

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.start(url: url, loop: loop, muted: muted)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.playerLayer.videoGravity = fit == .fill ? .resizeAspectFill : .resizeAspect
        view.playerLayer.player?.isMuted = muted
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.stop()
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        private var looper: AVPlayerLooper?

        func start(url: URL, loop: Bool, muted: Bool) {
            backgroundColor = .black
            let item = AVPlayerItem(url: url)
            let player = AVQueuePlayer()
            // Keep rendering in our own layer on the external screen instead of
            // handing the video over to AirPlay "external playback".
            player.allowsExternalPlayback = false
            player.preventsDisplaySleepDuringVideoPlayback = true
            player.isMuted = muted
            if loop {
                looper = AVPlayerLooper(player: player, templateItem: item)
            } else {
                player.insert(item, after: nil)
                player.actionAtItemEnd = .pause
            }
            playerLayer.player = player
            player.play()
        }

        func stop() {
            playerLayer.player?.pause()
            looper?.disableLooping()
            looper = nil
            playerLayer.player = nil
        }
    }
}
