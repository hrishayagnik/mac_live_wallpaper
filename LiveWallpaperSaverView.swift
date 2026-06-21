import ScreenSaver
import AVFoundation

@objc(LiveWallpaperSaverView)
public class LiveWallpaperSaverView: ScreenSaverView {
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?

    public override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        wantsLayer = true
        animationTimeInterval = 1.0 / 30.0
        setupPlayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        setupPlayer()
    }

    private func setupPlayer() {
        // The video is bundled inside the .saver package itself
        // (Contents/Resources/wallpaper.mov) so the screensaver is self-contained.
        guard let url = Bundle(for: type(of: self)).url(forResource: "wallpaper", withExtension: "mov") else {
            NSLog("LiveWallpaperSaver: could not find wallpaper.mov in bundle resources")
            return
        }

        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer()
        let looper = AVPlayerLooper(player: player, templateItem: item)

        let pLayer = AVPlayerLayer(player: player)
        pLayer.frame = bounds
        pLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(pLayer)

        queuePlayer = player
        playerLooper = looper
        playerLayer = pLayer

        player.isMuted = true
        player.play()
    }

    public override func layout() {
        super.layout()
        playerLayer?.frame = bounds
    }

    public override func animateOneFrame() {
        // No-op — AVPlayer drives its own rendering via the layer,
        // independent of this callback.
    }

    public override var hasConfigureSheet: Bool { false }
    public override var configureSheet: NSWindow? { nil }
}
